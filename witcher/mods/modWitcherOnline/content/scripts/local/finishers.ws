// Everyone's finishers on the other players' screens (docs/dev/FINISHERS.md): the killer names the victim and the
// animation, and every other game plays both halves, the killer's on that player's character and the victim's on its
// copy. The copy dies when that is over. Without a word from the killer a copy dies at once, as it always did.
//
//   fi <epoch> <finisher> <time> <netId> <animation> <seconds since it began>     sent for a second, as "dm" is
//      a member's, sent until its victim is down, goes on with: <x> <y> <z> <yaw> <wound or -> <limp 0/1>
//
// A member's needs the leader's word first, for the monster is the leader's. The member's hit says that it could end in
// a finisher ("f:1", SendHits); if it kills, the leader holds the monster (HoldForFinisher) and answers:
//
//   fa <epoch> <count> {member, session, hit, netId}
//
// The member then makes the game's own finisher on its copy, about when it would have begun anyway (the game waits for
// the end of the blow). The leader's monster dies when the member's does, or after a second without a finisher.
//
// The game's own pairing (W3SyncAnimationManager) is never called for someone else's finisher: it moves thePlayer's
// camera and blocks his interactions.

// how long a finisher may take to begin after the killing blow, before the monster just dies (s)
function WO_FINISHER_WAIT() : float { return 1.0; }

class r_FinisherGrant
{
    public var user : string;
    public var session : int;
    public var seq : int;
    public var netId : int;
    public var at : float;
}

class r_CoopFinishers
{
    public var on : bool;            // tests: off, and copies die at once again

    // the killer: the leader, or a member (from victim on)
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

    private var endedAt : float;     // a member's victim went limp then (0: not yet)

    // the leader's answers to members
    private var grants : array<r_FinisherGrant>;
    private var grantsSentAt : float;

    // a member's own, agreed and not yet begun
    private var own : CNewNPC;
    private var ownSince : float;
    private var ownSignalAt : float;

    // who sees one
    private var heardFrom : array<string>;   // the last finisher acted on, by player
    private var heardWhich : array<string>;

    // tests
    public var started, told, held, played, refused : int;
    public var lastRefused : string;
    public var granted, asked, expired : int;
    public var deaf : bool;          // tests: the leader's answers are not heard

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
        if(coop.GetRole() == 1)
        {
            netId = coop.HostNetIdOf((CNewNPC)slave);
        }
        else if(coop.GetRole() == 2 && slave == own)
        {
            netId = coop.PuppetNetIdOf(own);
            own = NULL;
            coop.BodyFallsAt((CActor)slave, WO_Now() + 6.0);
        }
        else
        {
            return;
        }
        anim = WO_FinisherShown(NameToString(chosen));
        if(netId == 0 || anim == "")
        {
            Refuse(NameToString(chosen) + " on monster " + netId);
            return;
        }
        victim = (CActor)slave;
        waitsFor = NULL;
        started += 1;
        endedAt = 0;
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

    // ---------------------------------------------------------------- the leader and a member's finisher

    public function Grant(user : string, seq : int, id : int)
    {
        var g : r_FinisherGrant;

        g = new r_FinisherGrant in this;
        g.user = user;
        g.session = StringToInt(WO_Str(3), 0);   // (called while that member's hits are read)
        g.seq = seq;
        g.netId = id;
        g.at = WO_Now();
        grants.PushBack(g);
        granted += 1;
        grantsSentAt = -999;
        WO_PartyLog("FINISHER agreed: " + user + " on " + id);
    }

    public function IsOn() : bool
    {
        return on;
    }

    public function OnExpired()
    {
        expired += 1;
    }

    public function SendGrants(now : float, epoch : int)
    {
        var text : string;
        var i : int;

        for(i = grants.Size() - 1; i >= 0; i -= 1)
        {
            if(now - grants[i].at > 1.0)
            {
                grants.Erase(i);
            }
        }
        if(grants.Size() == 0 || now - grantsSentAt < 0.1)
        {
            return;
        }
        grantsSentAt = now;
        text = "coop fa " + epoch + " " + grants.Size();
        for(i = 0; i < grants.Size(); i += 1)
        {
            text += " " + grants[i].user + " " + grants[i].session + " " + grants[i].seq + " " + grants[i].netId;
        }
        WO_Send(text);
    }

    // ---------------------------------------------------------------- a member's own

    public function OnGrants(count : int, epoch : int)
    {
        var coop : r_CoopEnemies;
        var p : r_CoopPuppet;
        var me : string;
        var n, i, idx : int;

        if(!on || deaf || count < 3 || StringToInt(WO_Str(1), 0) != epoch)
        {
            return;
        }
        coop = CoopEnemiesHere();
        me = theGame.r_getMultiplayerClient().getUsername();
        n = StringToInt(WO_Str(2), 0);
        for(i = 0; i < n; i += 1)
        {
            idx = 3 + i * 4;
            if(idx + 3 < count && WO_Str(idx) == me && StringToInt(WO_Str(idx + 1), 0) == coop.GetSession())
            {
                p = coop.PuppetByNetId(StringToInt(WO_Str(idx + 3), 0));
                if(p)
                {
                    // the server repeats the last answer: each is acted on once, and only while it is fresh
                    if(p.finishSeq > 0 && StringToInt(WO_Str(idx + 2), 0) <= p.finishSeq)
                    {
                        p.finishSeq = 0;
                        Begin(coop, p);
                    }
                }
            }
        }
    }

    private function Begin(coop : r_CoopEnemies, p : r_CoopPuppet)
    {
        if(!p.npc || !p.alive || p.finishUntil > 0 || own || WO_Now() - p.finishAskedAt > 0.8)
        {
            Refuse("agreed too late, or the copy is dead already");
            return;
        }
        if(!WO_CanStrike(p.npc))
        {
            Refuse("agreed, but this player cannot any more");
            return;
        }
        asked += 1;
        own = p.npc;
        ownSince = WO_Now();
        ownSignalAt = ownSince + 0.1;   // the death has to be under way to hear it
        coop.BeginOwnFinisher(p);
        WO_PartyLog("FINISHER agreed by the leader on " + p.netId + ", " + FloatToStringPrec(ownSince - p.finishAskedAt, 2) + " s after the blow");
    }

    public function MemberTick(now : float, epoch : int)
    {
        var coop : r_CoopEnemies;

        coop = CoopEnemiesHere();
        if(own)
        {
            if(now - ownSince > 0.9)
            {
                own = NULL;
                Refuse("the game did not begin it");
                thePlayer.OnBlockAllCombatTickets(false);
                thePlayer.SetFinisherVictim(NULL);
            }
            else if(now > ownSignalAt && !thePlayer.isInFinisher && (thePlayer.GetBIsCombatActionAllowed() || now - ownSince > 0.5))
            {
                // the end of the blow gives this signal by itself (OnAnimEvent_ActionBlend), unless it had passed
                ownSignalAt = now + 0.1;
                own.SignalGameplayEvent('Finisher');
            }
        }
        if(victim)
        {
            SendOwn(coop, now, epoch);
        }
    }

    private function SendOwn(coop : r_CoopEnemies, now : float, epoch : int)
    {
        var dc : CDismembermentComponent;
        var pos : Vector;
        var wound, limp : string;

        if(endedAt == 0 && victim.IsRagdolled())
        {
            endedAt = now;
            coop.BodyFallsAt(victim, now);
        }
        if((endedAt > 0 && now - endedAt > 1.0) || now - startedAt > 8.0)
        {
            victim = NULL;
            return;
        }
        if(now - sentAt < 0.1)
        {
            return;
        }
        sentAt = now;
        sends += 1;
        told += 1;
        wound = "-";
        dc = (CDismembermentComponent)victim.GetComponentByClassName('CDismembermentComponent');
        if(dc)
        {
            if(dc.GetVisibleWoundName() != '')
            {
                wound = NameToString(dc.GetVisibleWoundName());
            }
        }
        limp = "0";
        if(endedAt > 0)
        {
            limp = "1";
        }
        pos = victim.GetWorldPosition();
        WO_Send("coop fi " + epoch + " " + coop.GetSession() + "." + started + " " + sends + " " + netId + " " + anim + " "
            + FloatToStringPrec(now - startedAt, 2) + " " + FloatToStringPrec(pos.X, 2) + " " + FloatToStringPrec(pos.Y, 2) + " "
            + FloatToStringPrec(pos.Z, 2) + " " + FloatToStringPrec(victim.GetHeading(), 1) + " " + wound + " " + limp);
    }

    // ---------------------------------------------------------------- who sees one

    // whether this finisher of that player's was not heard of before
    private function IsNew(sender : string, which : string) : bool
    {
        var i : int;

        i = heardFrom.FindFirst(sender);
        if(i < 0)
        {
            heardFrom.PushBack(sender);
            heardWhich.PushBack(which);
            return true;
        }
        if(heardWhich[i] == which)
        {
            return false;
        }
        heardWhich[i] = which;
        return true;
    }

    // a member's finisher on the leader's own monster
    private function OnMembers(coop : r_CoopEnemies, sender : string, count : int, fresh : bool)
    {
        var other : r_RemotePlayer;
        var which : string;
        var pos : Vector;
        var late : float;
        var id : int;

        if(count < 13)
        {
            return;
        }
        id = StringToInt(WO_Str(4), 0);
        which = WO_Str(5);
        late = StringToFloat(WO_Str(6), 0);
        if(fresh)
        {
            other = mpghosts_getPlayer(sender);
            if(late > 1.0 || WO_FinisherShown(which) != which || !other)
            {
                Refuse("late " + FloatToStringPrec(late, 2) + " or unknown: " + which);
                return;
            }
            if(!coop.PlayFinisherOnHeld(sender, id, which, WO_FinisherLength(which) - late))
            {
                Refuse("monster " + id + " is not held for " + sender);
                return;
            }
            if(other.ghost)
            {
                other.playFinisher(WO_ToName("mp_" + which), WO_FinisherLength(which) - late);
            }
            played += 1;
            WO_PartyLog("FINISHER seen: " + which + " on " + id + ", " + FloatToStringPrec(late, 2) + " s late");
        }
        pos.X = StringToFloat(WO_Str(7), 0);
        pos.Y = StringToFloat(WO_Str(8), 0);
        pos.Z = StringToFloat(WO_Str(9), 0);
        pos.W = 1;
        coop.FollowHeld(sender, id, pos, StringToFloat(WO_Str(10), 0), WO_Str(11), WO_Str(12) == "1");
    }

    public function OnFinisher(sender : string, count : int, epoch : int)
    {
        var coop : r_CoopEnemies;
        var p : r_CoopPuppet;
        var other : r_RemotePlayer;
        var which : string;
        var late : float;
        var fresh : bool;

        if(!on || count < 7)
        {
            return;
        }
        if(StringToInt(WO_Str(1), 0) != epoch)
        {
            return;
        }
        fresh = IsNew(sender, epoch + ":" + WO_Str(2));
        coop = CoopEnemiesHere();
        if(coop.GetRole() == 1)
        {
            OnMembers(coop, sender, count, fresh);
            return;
        }
        if(!fresh)
        {
            return;
        }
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

// Whether this player stands as the game wants it for a finisher on this man (CanPerformFinisher, damageManagerProcessor):
// the part that has to hold again when the leader's answer comes.
function WO_CanStrike(npc : CNewNPC) : bool
{
    var gap : Vector;

    if(!GetWitcherPlayer() || !npc)
    {
        return false;
    }
    if(!thePlayer.IsAlive() || thePlayer.isInFinisher || thePlayer.IsInAir() || thePlayer.IsUsingVehicle()
        || thePlayer.IsCurrentSignChanneled() || thePlayer.IsSecondaryWeaponHeld() || theGame.IsDialogOrCutscenePlaying())
    {
        return false;
    }
    if(!thePlayer.IsWeaponHeld('steelsword') && !thePlayer.IsWeaponHeld('silversword'))
    {
        return false;
    }
    if(thePlayer.inv.IsIdValid(thePlayer.inv.GetItemFromSlot('l_weapon')))
    {
        return false;
    }
    gap = npc.GetWorldPosition() - thePlayer.GetWorldPosition();
    return (AbsF(gap.Z) < 0.4 || thePlayer.forceFinisher) && VecLength2D(gap) < 4;   // (forced: any height, as in the game)
}

// ...and the rest of it, with the game's own odds. Whether it may have one at all is the leader's
// to say (HoldForFinisher): a copy carries 'DisableFinishers' (MakePuppet), and its template's own immortality.
function WO_MayFinish(npc : CNewNPC) : bool
{
    var targets : array<CActor>;
    var other : CNewNPC;
    var chance, above, i : int;

    if(theGame.GetInGameConfigWrapper().GetVarValue('Gameplay', 'AutomaticFinishersEnabled') != "true")
    {
        return false;
    }
    if(!WO_CanStrike(npc))
    {
        return false;
    }
    if(!npc.IsHuman() || npc.IsWoman() || npc.IsKnockedUnconscious() || npc.HasBuff(EET_Knockdown)
        || npc.HasBuff(EET_HeavyKnockdown) || npc.HasBuff(EET_Ragdoll) || npc.HasBuff(EET_Frozen))
    {
        return false;
    }
    if(thePlayer.forceFinisher)
    {
        return true;
    }
    targets = thePlayer.GetMoveTargets();
    for(i = 0; i < targets.Size(); i += 1)
    {
        other = (CNewNPC)targets[i];
        if(other && other != npc)
        {
            if(other.IsAttacking() && VecDistanceSquared(thePlayer.GetWorldPosition(), other.GetWorldPosition()) < 7)
            {
                return false;
            }
        }
    }
    above = npc.currentLevel - thePlayer.GetLevel();
    chance = theGame.params.FINISHER_ON_DEATH_CHANCE;
    if(targets.Size() <= 1 || GetWitcherPlayer().IsMutationActive(EPMT_Mutation3))
    {
        chance = 100;
    }
    else if(npc.HasBuff(EET_Confusion) || npc.HasBuff(EET_AxiiGuardMe))
    {
        chance = 75 - above;
    }
    else if(above < -5)
    {
        chance = chance - above;
    }
    return RandRange(100) < chance && theGame.GetWorld().NavigationCircleTest(npc.GetWorldPosition(), 2.0);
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
