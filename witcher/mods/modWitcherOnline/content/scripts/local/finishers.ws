// The leader's finishers on the other players' screens (docs/dev/FINISHERS.md): the leader names the victim and the
// animation, and every member's game plays both halves, the killer's on the leader's character and the victim's on its
// copy. The copy dies when that is over. Without a word from the leader a copy dies at once, as it always did.
//
//   fi <epoch> <finisher> <time> <netId> <animation> <seconds since it began>     sent for a second, as "dm" is
//
// The game's own pairing (W3SyncAnimationManager) is never called for someone else's finisher: it moves thePlayer's
// camera and blocks his interactions.

// how long the leader's game may take between the killing blow and the finisher before the death is told anyway (s)
function WO_FINISHER_WAIT() : float { return 1.0; }

class r_CoopFinishers
{
    public var on : bool;            // tests: off, and copies die at once again

    // leader
    private var waitsFor : CActor;   // killed for a finisher that has not begun
    private var waitsSince : float;
    private var victim : CActor;     // the one under way
    private var anim : string;
    private var netId : int;
    private var startedAt : float;
    private var length : float;
    private var sentAt : float;
    private var sends : int;
    private var chosen : name;       // what the game picked, for the pairing that follows it

    // member
    private var heard : int;         // the last finisher acted on
    private var heardEpoch : int;

    // tests
    public var started, told, held, played, refused : int;
    public var lastRefused : string;

    default on = true;
    default sentAt = -999;

    // ---------------------------------------------------------------- the leader's

    public function OnChosen(picked : name)
    {
        chosen = picked;
    }

    // the game pairs this Geralt with a victim
    public function OnPaired(master : CEntity, slave : CEntity)
    {
        var coop : r_CoopEnemies;

        coop = CoopEnemiesHere();
        if(!on || !coop || master != thePlayer)
        {
            return;
        }
        if(coop.GetRole() != 1)
        {
            return;
        }
        netId = coop.HostNetIdOf((CNewNPC)slave);
        anim = WO_FinisherShown(NameToString(chosen));
        if(netId == 0 || anim == "")
        {
            Refuse(NameToString(chosen) + " on monster " + netId);
            return;
        }
        victim = (CActor)slave;
        waitsFor = NULL;
        started += 1;
        startedAt = WO_Now();
        length = WO_FinisherLength(anim);
        sentAt = -999;
        WO_PartyLog("FINISHER begins: " + NameToString(chosen) + " shown as " + anim + " on " + netId);
    }

    // whether this dead monster's death is not to be told yet
    public function HoldsDeath(npc : CActor, now : float) : bool
    {
        if(!on)
        {
            return false;
        }
        if(victim && npc == victim)
        {
            return now - startedAt < length && !npc.IsRagdolled();   // limp: the others' copy falls now too
        }
        if(npc != thePlayer.GetFinisherVictim() || !npc.HasAbility('ForceFinisher'))
        {
            return false;
        }
        if(waitsFor != npc)
        {
            waitsFor = npc;
            waitsSince = now;
        }
        held += 1;
        return now - waitsSince < WO_FINISHER_WAIT() && !npc.IsRagdolled();
    }

    public function Send(now : float, epoch : int)
    {
        if(!victim || now - startedAt > 1.0 || now - sentAt < 0.1)
        {
            return;
        }
        sentAt = now;
        sends += 1;
        told += 1;
        WO_Send("coop fi " + epoch + " " + started + " " + sends + " " + netId + " " + anim + " "
            + FloatToStringPrec(now - startedAt, 2));
    }

    // ---------------------------------------------------------------- a member's

    public function OnFinisher(sender : string, count : int, epoch : int)
    {
        var coop : r_CoopEnemies;
        var p : r_CoopPuppet;
        var other : r_RemotePlayer;
        var which : string;
        var late : float;

        if(!on || count < 7)
        {
            return;
        }
        if(StringToInt(WO_Str(1), 0) != epoch)
        {
            return;
        }
        if(heardEpoch == epoch && heard == StringToInt(WO_Str(2), 0))
        {
            return;
        }
        heardEpoch = epoch;
        heard = StringToInt(WO_Str(2), 0);
        coop = CoopEnemiesHere();
        p = coop.PuppetByNetId(StringToInt(WO_Str(4), 0));
        which = WO_Str(5);
        late = StringToFloat(WO_Str(6), 0);
        other = mpghosts_getPlayer(sender);
        // any doubt, and the copy just dies
        if(!p || !other)
        {
            Refuse("no copy or no character");
            return;
        }
        if(!p.npc || !p.alive || !other.ghost)
        {
            Refuse("the copy is dead already, or the character is gone");
            return;
        }
        if(late > 1.0 || WO_FinisherShown(which) != which)
        {
            Refuse("late " + FloatToStringPrec(late, 2) + " or unknown: " + which);
            return;
        }
        if(!coop.PlayFinisherOn(p, which, WO_FinisherLength(which) - late))
        {
            Refuse("its slot took no " + which);
            return;
        }
        other.playFinisher(WO_ToName("mp_" + which), WO_FinisherLength(which) - late);
        played += 1;
        WO_PartyLog("FINISHER seen: " + which + " on " + p.netId + ", " + FloatToStringPrec(late, 2) + " s late");
    }

    private function Refuse(why : string)
    {
        refused += 1;
        lastRefused = why;
        WO_PartyLog("FINISHER not shown: " + why);
    }
}

// The finisher the others see for this one. The mod's characters have the killer's half of eight; another becomes one
// of these from the same stance, on both bodies. "" for what is no killing blow (a hilt or a head butt).
function WO_FinisherShown(anim : string) : string
{
    if(WO_FinisherLength(anim) > 0)
    {
        return anim;
    }
    if(StrFindFirst(anim, "man_finisher_") != 0 || StrFindFirst(anim, "_hilt_") >= 0 || StrFindFirst(anim, "finisher_head_") >= 0)
    {
        return "";
    }
    if(StrFindFirst(anim, "_lp") > 0)
    {
        return "man_finisher_02_lp";
    }
    return "man_finisher_01_rp";
}

function WO_FinisherLength(anim : string) : float
{
    switch(anim)
    {
        case "man_finisher_01_rp": return 3.03;
        case "man_finisher_02_lp": return 3.7;
        case "man_finisher_03_rp": return 4.37;
        case "man_finisher_04_lp": return 4.3;
        case "man_finisher_05_rp": return 4.0;
        case "man_finisher_06_lp": return 3.9;
        case "man_finisher_07_lp": return 4.67;
        case "man_finisher_08_lp": return 4.1;
        default: return 0;
    }
}

@wrapMethod(W3SyncAnimationManager)
function GetFinisherSynAnimName(optional nonLethalFinisher : bool) : name
{
    var picked : name;
    var coop : r_CoopEnemies;

    picked = wrappedMethod(nonLethalFinisher);
    coop = CoopEnemiesHere();
    if(coop)
    {
        coop.GetFinishers().OnChosen(picked);
    }
    return picked;
}

@wrapMethod(W3SyncAnimationManager)
function SetupSimpleSyncAnim(syncAction : name, master, slave : CEntity) : bool
{
    var done : bool;
    var coop : r_CoopEnemies;

    done = wrappedMethod(syncAction, master, slave);
    if(done && syncAction == 'DeathFinisher')   // (refused, the victim just falls)
    {
        coop = CoopEnemiesHere();
        if(coop)
        {
            coop.GetFinishers().OnPaired(master, slave);
        }
    }
    return done;
}
