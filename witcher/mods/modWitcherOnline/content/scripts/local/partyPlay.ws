// What a party shares beyond its monsters and quests: the leader's difficulty, helping a fallen friend up,
// invitations, and word of what the others are doing.
//
// Every player says its own state on the "ps" channel (SendState); nobody decides for anyone else:
//   ps <count> <party> <difficulty> <down 0/1> <fall> <helped user> <their fall> <invited user> <invitation> <disbanded>
// <party> is the leader's name, "-" outside a party. <fall>, <invitation> and <disbanded> are counters, so a state the
// server repeats is acted on once. Names go through CoopEncode.

// ---- the rules, in one place. Provisional: the owner has yet to confirm them (issue #14)

// how close a friend has to stand to help someone up (m), and for how long (s)
function WO_HELP_RANGE() : float { return 2.5; }
function WO_HELP_TIME() : float { return 3.0; }
// nobody came: back up alone after this long (s)
function WO_DOWN_TIME() : float { return 30.0; }
// everyone down: back up after this long (s), for this part of one's crowns, at most so many
function WO_WIPE_TIME() : float { return 5.0; }
function WO_WIPE_CROWNS() : float { return 0.1; }
function WO_WIPE_CROWNS_MAX() : int { return 500; }
// health one gets up with: helped, alone, after everyone fell
function WO_HEALTH_HELPED() : float { return 0.5; }
function WO_HEALTH_ALONE() : float { return 0.25; }
function WO_HEALTH_WIPE() : float { return 0.5; }
// nothing hurts for this long after getting up (s)
function WO_SAFE_TIME() : float { return 3.0; }

class r_PartyMate
{
    public var user : string;
    public var heardAt : float;
    public var party : string;
    public var difficulty : int;
    public var down : bool;
    public var fall : int;
    public var helps : string;       // whom they helped up, and which of that player's falls
    public var helpsFall : int;
    public var invites : string;     // whom they invited last
    public var invitation : int;
    public var disbanded : int;
    public var known : bool;         // heard before: counters are compared from then on
    public var closeSince : float;   // since when this player has been standing next to them (-1: not)
    public var toldDown : int;       // the fall already told
    public var menu : string;        // the menu they were in when last looked at

    default closeSince = -1;
    default menu = "none";
}

class r_PartyPlay
{
    private var mates : array<r_PartyMate>;

    // what this player says
    private var sentText : string;
    private var sentAt : float;
    private var sent : int;
    private var fall : int;
    private var helps : string;
    private var helpsFall : int;
    private var invites : string;
    private var invitation : int;
    private var disbanded : int;

    // difficulty: the leader's, while in their party; ownDifficulty is what to go back to (0: nothing changed)
    private var ownDifficulty : int;
    private var ownLowest : int;
    private var partyDifficulty : int;

    // this player's fall
    private var dying : bool;        // the game is handling a death that will be a fall
    private var down : bool;
    private var downAt : float;
    private var wipeAt : float;      // when everyone was first seen down (-1: not so)
    private var upAt : float;
    private var safeUntil : float;
    private var quickFalls : int;
    private var steel, silver : SItemUniqueId;

    private var askedInvite : string; // the player whose invitation is on screen
    private var pendingInvite : string;
    private var pendingInviteAt : float;
    private var farTold : bool;
    private var regionTold : bool;
    private var farSince : float;

    // tests: off, and a death is the game's own again
    public var fallsOn : bool;
    public var fallsCounted, helpedUp, gotUpAlone, wipes, toldFar : int;

    default fallsOn = true;
    default sentAt = -999;
    default wipeAt = -1;
    default upAt = -999;
    default farSince = -1;

    public function Tick(now : float, role : int)
    {
        if(!thePlayer)
        {
            return;
        }
        ForgetSilent(now);
        TickDifficulty(role);
        TickDown(now);
        TickHelp(now);
        TickInvitation(now);
        TickNotices(now, role);
        SendState(now);
    }

    // ---------------------------------------------------------------- the channel

    private function SendState(now : float)
    {
        var client : r_MultiplayerClient;
        var text, party : string;

        client = theGame.r_getMultiplayerClient();
        party = client.getUsername();
        if(client.getInParty())
        {
            party = client.getJoinedParty();
        }
        text = CoopEncode(party) + " " + theGame.GetDifficultyLevel() + " " + WO_Bit(down) + " " + fall + " "
            + CoopEncode(helps) + " " + helpsFall + " " + CoopEncode(invites) + " " + invitation + " " + disbanded;
        if((text != sentText && now - sentAt >= 0.1) || now - sentAt >= 1.0)
        {
            sentText = text;
            sentAt = now;
            sent += 1;
            WO_Send("coop ps " + sent + " " + text);
        }
    }

    public function OnState(sender : string, count : int)
    {
        var m : r_PartyMate;
        var oldInvitation, oldDisbanded : int;
        var client : r_MultiplayerClient;

        if(count < 11)
        {
            return;
        }
        client = theGame.r_getMultiplayerClient();
        m = MateOf(sender);
        if(!m)
        {
            m = new r_PartyMate in this;
            m.user = sender;
            mates.PushBack(m);
        }
        oldInvitation = m.invitation;
        oldDisbanded = m.disbanded;
        m.heardAt = WO_Now();
        m.party = CoopDecode(WO_Str(2));
        m.difficulty = StringToInt(WO_Str(3), 0);
        m.down = WO_Str(4) == "1";
        m.fall = StringToInt(WO_Str(5), 0);
        m.helps = CoopDecode(WO_Str(6));
        m.helpsFall = StringToInt(WO_Str(7), 0);
        m.invites = CoopDecode(WO_Str(8));
        m.invitation = StringToInt(WO_Str(9), 0);
        m.disbanded = StringToInt(WO_Str(10), 0);

        if(down && m.helps == client.getUsername() && m.helpsFall == fall && InMyParty(m))
        {
            helpedUp += 1;
            GetUp(WO_HEALTH_HELPED());
            Say(sender + " " + WO_Text(2111114284));
        }
        if(m.known && m.invitation != oldInvitation && m.invites == client.getUsername() && !InMyParty(m))
        {
            pendingInvite = sender;
            pendingInviteAt = WO_Now();
        }
        if(m.known && m.disbanded != oldDisbanded && client.getInParty() && client.getJoinedParty() == sender)
        {
            client.leaveParty();
            Say(sender + " " + WO_Text(2111114292));
        }
        m.known = true;
    }

    private function MateOf(user : string) : r_PartyMate
    {
        var i : int;

        for(i = 0; i < mates.Size(); i += 1)
        {
            if(mates[i].user == user)
            {
                return mates[i];
            }
        }
        return NULL;
    }

    // a player not heard of for 10 s says nothing any more: a game that hangs must not keep a party down, or up
    private function ForgetSilent(now : float)
    {
        var i : int;

        for(i = mates.Size() - 1; i >= 0; i -= 1)
        {
            if(now - mates[i].heardAt > 10.0)
            {
                mates.Erase(i);
            }
        }
    }

    // whose party this player is in: a leader is in its own
    private function MyParty() : string
    {
        var client : r_MultiplayerClient;

        client = theGame.r_getMultiplayerClient();
        if(client.getInParty())
        {
            return client.getJoinedParty();
        }
        return client.getUsername();
    }

    private function InMyParty(m : r_PartyMate) : bool
    {
        return m.party != "" && m.party == MyParty();
    }

    private function CountMates() : int
    {
        var i, n : int;

        for(i = 0; i < mates.Size(); i += 1)
        {
            if(InMyParty(mates[i]))
            {
                n += 1;
            }
        }
        return n;
    }

    private function Say(text : string)
    {
        theGame.GetGuiManager().ShowNotification(text);
        WO_PartyLog("PARTY " + text);
    }

    // ---------------------------------------------------------------- difficulty

    // A member plays on the leader's difficulty. Its own comes back when it leaves, and the lowest difficulty its
    // save has seen (an achievement goes by it) stays what it was. The fact keeps both in a save made meanwhile.
    private function TickDifficulty(role : int)
    {
        var client : r_MultiplayerClient;
        var leader : r_PartyMate;
        var kept, current : int;

        client = theGame.r_getMultiplayerClient();
        current = theGame.GetDifficultyLevel();
        kept = FactsQuerySum("wo_own_difficulty");
        if(ownDifficulty == 0 && kept > 0)
        {
            ownDifficulty = kept / 10;   // a save made in a party
            ownLowest = kept - ownDifficulty * 10;
        }
        if(role != 2)
        {
            partyDifficulty = 0;
            if(ownDifficulty > 0)
            {
                if(current != ownDifficulty)
                {
                    SetDifficulty(ownDifficulty);
                    Say(WO_Text(2111114276) + " " + WO_DifficultyText(ownDifficulty));
                }
                FactsSet("wo_own_difficulty", 0);
                ownDifficulty = 0;
            }
            return;
        }
        leader = MateOf(client.getJoinedParty());
        if(!leader)
        {
            return;   // not heard yet: whatever is set stays
        }
        if(leader.difficulty < 1 || leader.difficulty > 4 || current < 1)
        {
            return;
        }
        if(current == leader.difficulty)
        {
            partyDifficulty = current;
            return;
        }
        if(ownDifficulty == 0)
        {
            ownDifficulty = current;
            ownLowest = theGame.GetLowestDifficultyUsed();
            FactsSet("wo_own_difficulty", ownDifficulty * 10 + ownLowest);
        }
        if(partyDifficulty == leader.difficulty)
        {
            Say(WO_Text(2111114275));   // it was the leader's: this player changed it in the options
        }
        else
        {
            Say(WO_Text(2111114274) + " " + WO_DifficultyText(leader.difficulty));
        }
        SetDifficulty(leader.difficulty);
        partyDifficulty = leader.difficulty;
    }

    private function SetDifficulty(level : int)
    {
        WO_PartyLog("PARTY difficulty " + theGame.GetDifficultyLevel() + " -> " + level + " own=" + ownDifficulty);
        theGame.SetDifficultyLevel(level);
        theGame.OnDifficultyChanged(level);
        if(ownLowest > 0)
        {
            theGame.SetLowestDifficultyUsed(ownLowest);
        }
    }

    // ---------------------------------------------------------------- down, and up again

    public function IsDown() : bool
    {
        return down;
    }

    // Before the game handles this player's death: true when it will be a fall, with friends there to help. On a
    // horse or a boat, and as Ciri, a death stays the game's own. So does the third in a row within seconds of getting
    // up: whatever kills there (deep water, a hole in the ground) would do it forever.
    public function OnDying()
    {
        var now : float;

        now = WO_Now();
        dying = false;
        if(!fallsOn || down || CountMates() < 1)
        {
            return;
        }
        if(thePlayer.IsUsingVehicle() || thePlayer.IsCiri())
        {
            return;
        }
        if(now - upAt < 10.0)
        {
            quickFalls += 1;
        }
        else
        {
            quickFalls = 0;
        }
        if(quickFalls >= 2)
        {
            quickFalls = 0;
            return;
        }
        thePlayer.GetInventory().GetItemEquippedOnSlot(EES_SteelSword, steel);
        thePlayer.GetInventory().GetItemEquippedOnSlot(EES_SilverSword, silver);
        dying = true;
    }

    // whether the game's death screen is not to come (CR4ScriptedHud.StartDeathTimer)
    public function HoldsDeathScreen() : bool
    {
        return dying;
    }

    // After it: a player who only fell unconscious (guards, fist fights) is still the game's own business.
    public function OnDied()
    {
        if(!dying)
        {
            return;
        }
        dying = false;
        if(thePlayer.IsAlive() || thePlayer.GetCurrentStateName() == 'Unconscious')
        {
            return;
        }
        down = true;
        fall += 1;
        fallsCounted += 1;
        downAt = WO_Now();
        wipeAt = -1;
        helps = "";
        theGame.RemoveTimeScale(theGame.GetTimescaleSource(ETS_DebugInput));
        theGame.FadeInAsync(0.3);
        theSound.LeaveGameState(ESGS_Death);
        Say(WO_Text(2111114281));
    }

    private function TickDown(now : float)
    {
        var hud : CR4ScriptedHud;
        var i, inParty, upright, crowns : int;

        if(!down)
        {
            return;
        }
        if(thePlayer.IsAlive())
        {
            down = false;   // a save was loaded, or the game brought this player back itself
            return;
        }
        for(i = 0; i < mates.Size(); i += 1)
        {
            if(InMyParty(mates[i]))
            {
                inParty += 1;
                if(!mates[i].down)
                {
                    upright += 1;
                }
            }
        }
        if(inParty == 0)
        {
            down = false;   // nobody left to play with: the game's own death
            hud = (CR4ScriptedHud)theGame.GetHud();
            if(hud)
            {
                hud.StartDeathTimer(0.1);
            }
            return;
        }
        // Everyone down holds from the first moment it is seen: the first to get up must not leave the others lying.
        if(upright == 0 && wipeAt < 0)
        {
            wipeAt = now;
        }
        if(wipeAt >= 0)
        {
            if(now - wipeAt >= WO_WIPE_TIME())
            {
                wipes += 1;
                crowns = Min(FloorF(thePlayer.GetMoney() * WO_WIPE_CROWNS()), WO_WIPE_CROWNS_MAX());
                thePlayer.RemoveMoney(crowns);
                GetUp(WO_HEALTH_WIPE());
                Say(WO_Text(2111114286) + " " + crowns + " " + WO_Text(2111114216));
            }
            return;
        }
        if(now - downAt >= WO_DOWN_TIME())
        {
            gotUpAlone += 1;
            GetUp(WO_HEALTH_ALONE());
            Say(WO_Text(2111114285));
        }
    }

    private function GetUp(health : float)
    {
        var now : float;

        now = WO_Now();
        down = false;
        wipeAt = -1;
        upAt = now;
        safeUntil = now + WO_SAFE_TIME();
        thePlayer.WO_GetUp(health);
        EquipAgain(steel, EES_SteelSword);
        EquipAgain(silver, EES_SilverSword);
        WO_PartyLog("PARTY up after " + FloatToStringPrec(now - downAt, 1) + " s, health "
            + FloatToStringPrec(thePlayer.GetHealthPercents(), 2));
    }

    // a death makes Geralt drop the sword in his hand (W3PlayerWitcher.OnDeath): it is still his, back on his back
    private function EquipAgain(item : SItemUniqueId, slot : EEquipmentSlots)
    {
        var worn : SItemUniqueId;

        if(!GetWitcherPlayer() || !thePlayer.GetInventory().IsIdValid(item))
        {
            return;
        }
        if(!thePlayer.GetInventory().GetItemEquippedOnSlot(slot, worn))
        {
            GetWitcherPlayer().EquipItemInGivenSlot(item, slot, false, false);
        }
    }

    // just back up: nothing hurts yet (r_CoopEnemies.OnBeforeDamage)
    public function IsSafe() : bool
    {
        return WO_Now() < safeUntil;
    }

    // Standing next to a fallen friend gets them up. No key to find in a fight, and nothing the game uses already.
    private function TickHelp(now : float)
    {
        var p : r_RemotePlayer;
        var m : r_PartyMate;
        var near : bool;
        var i : int;

        for(i = 0; i < mates.Size(); i += 1)
        {
            m = mates[i];
            if(!m.down)
            {
                m.closeSince = -1;
                if(helps == m.user)
                {
                    helps = "";
                }
                continue;
            }
            if(!InMyParty(m))
            {
                continue;
            }
            if(m.toldDown != m.fall)
            {
                m.toldDown = m.fall;
                Say(m.user + " " + WO_Text(2111114282));
            }
            near = false;
            p = mpghosts_getPlayer(m.user);
            if(p && thePlayer.IsAlive() && !thePlayer.IsUsingVehicle() && !theGame.IsDialogOrCutscenePlaying())
            {
                near = p.area == WO_CurrentAreaCode();
                if(VecDistance(p.pos, thePlayer.GetWorldPosition()) > WO_HELP_RANGE())
                {
                    near = false;
                }
            }
            if(!near)
            {
                m.closeSince = -1;
                continue;
            }
            if(m.closeSince < 0)
            {
                m.closeSince = now;
                Say(WO_Text(2111114283) + " " + m.user + "...");
            }
            if(now - m.closeSince >= WO_HELP_TIME())
            {
                helps = m.user;
                helpsFall = m.fall;
            }
        }
    }

    // ---------------------------------------------------------------- invitations

    public function Invite(user : string)
    {
        var client : r_MultiplayerClient;

        client = theGame.r_getMultiplayerClient();
        if(client.getInParty())
        {
            Say(WO_Text(2111114294));
            return;
        }
        invites = user;
        invitation += 1;
        Say(WO_Text(2111114293) + " " + user);
    }

    // the leader sends everyone home
    public function Disband()
    {
        disbanded += 1;
        invites = "";
        Say(WO_Text(2111114295));
    }

    // asked when the player can answer: no menu or scene in the way, and not in a fight; for half a minute
    private function TickInvitation(now : float)
    {
        var guiManager : CR4GuiManager;

        if(pendingInvite == "")
        {
            return;
        }
        if(now - pendingInviteAt > 30.0)
        {
            pendingInvite = "";
            return;
        }
        guiManager = theGame.GetGuiManager();
        if(guiManager.IsAnyMenu() || guiManager.GetPopup('MessagePopup') || theGame.IsDialogOrCutscenePlaying()
            || thePlayer.IsInCombat() || !thePlayer.IsAlive())
        {
            return;
        }
        askedInvite = pendingInvite;
        pendingInvite = "";
        CoopEnemiesHere().AskJoinParty(askedInvite);
    }

    // ---------------------------------------------------------------- notices

    private function TickNotices(now : float, role : int)
    {
        var client : r_MultiplayerClient;
        var members : array<r_RemotePlayer>;
        var m : r_PartyMate;
        var i : int;

        if(role == 0)
        {
            farTold = false;
            regionTold = false;
            farSince = -1;
            return;
        }
        client = theGame.r_getMultiplayerClient();
        members = client.getPartyMembers();
        for(i = 0; i < members.Size(); i += 1)
        {
            m = MateOf(members[i].username);
            if(!m)
            {
                continue;
            }
            if(members[i].menuName != m.menu)
            {
                m.menu = members[i].menuName;
                if(m.menu == "IngameMenu" || m.menu == "CommonMenu")
                {
                    Say(m.user + " " + WO_Text(2111114287));
                }
                else if(m.menu == "PhotomodeMenu")
                {
                    Say(m.user + " " + WO_Text(2111114288));
                }
            }
            if(role == 2 && m.user == client.getJoinedParty())
            {
                TickDistance(now, members[i]);
            }
        }
    }

    // a member away from the leader is in a world of its own: said once each time it happens, after 5 s of it
    private function TickDistance(now : float, leader : r_RemotePlayer)
    {
        var far : bool;

        if(leader.menuName == "Teleporting" || theGame.IsDialogOrCutscenePlaying())
        {
            return;
        }
        if(leader.area != WO_CurrentAreaCode())
        {
            if(!regionTold && Waited(now))
            {
                regionTold = true;
                Say(WO_Text(2111114289));
            }
            return;
        }
        regionTold = false;
        far = VecDistance(leader.pos, thePlayer.GetWorldPosition()) > COOP_SHARE_RANGE() * 1.5;
        if(!far)
        {
            farSince = -1;
            if(VecDistance(leader.pos, thePlayer.GetWorldPosition()) < COOP_SHARE_RANGE())
            {
                farTold = false;
            }
            return;
        }
        if(!farTold && Waited(now))
        {
            farTold = true;
            toldFar += 1;
            Say(WO_Text(2111114290));
        }
    }

    private function Waited(now : float) : bool
    {
        if(farSince < 0)
        {
            farSince = now;
        }
        return now - farSince >= 5.0;
    }

    public function StateText() : string
    {
        var p : r_RemotePlayer;
        var mate : string;

        if(mates.Size() > 0)
        {
            p = mpghosts_getPlayer(mates[0].user);
            mate = " mate=" + mates[0].user + " down=" + mates[0].down;
            if(p)
            {
                mate += " area=" + p.area + "/" + WO_CurrentAreaCode() + " m=" + FloatToStringPrec(VecDistance(p.pos, thePlayer.GetWorldPosition()), 1);
            }
        }
        return "down=" + down + " fall=" + fall + " falls=" + fallsCounted + " helped=" + helpedUp + " alone=" + gotUpAlone
            + " wipes=" + wipes + " mates=" + CountMates() + "/" + mates.Size() + " helps=" + CoopEncode(helps)
            + " difficulty=" + theGame.GetDifficultyLevel() + " own=" + ownDifficulty
            + " lowest=" + (int)theGame.GetLowestDifficultyUsed() + mate;
    }
}

function WO_PartyLog(text : string)
{
    LogChannel('WOParty', text);
}

function WO_Bit(value : bool) : string
{
    if(value)
    {
        return "1";
    }
    return "0";
}

function WO_DifficultyText(level : int) : string
{
    switch(level)
    {
        case 1: return WO_Text(2111114277);
        case 2: return WO_Text(2111114278);
        case 3: return WO_Text(2111114279);
        case 4: return WO_Text(2111114280);
        default: return "?";
    }
}

function PartyPlayHere() : r_PartyPlay
{
    var coop : r_CoopEnemies;

    coop = CoopEnemiesHere();
    if(coop)
    {
        return coop.GetPartyPlay();
    }
    return NULL;
}

@wrapMethod(W3PlayerWitcher)
function OnDeath(damageAction : W3DamageAction)
{
    var party : r_PartyPlay;

    party = PartyPlayHere();
    if(party)
    {
        party.OnDying();
    }
    wrappedMethod(damageAction);
    if(party)
    {
        party.OnDied();
    }
}

@wrapMethod(CR4ScriptedHud)
function StartDeathTimer(duration : float)
{
    var party : r_PartyPlay;

    party = PartyPlayHere();
    if(party)
    {
        if(party.HoldsDeathScreen())
        {
            return;
        }
    }
    wrappedMethod(duration);
}

// Back on one's feet where one fell. The game's own way back (CActor.Revive) undoes what a death blocks: actions,
// saving, effects, stats. The rest undoes its looks, as the game does for its resurrection cheat.
@addMethod(CR4Player)
function WO_GetUp(health : float)
{
    Revive();
    SetKinematic(true);
    EnableFindTarget(true);
    SetBehaviorVariable('Ragdoll_Weight', 0.0);
    RaiseForceEvent('RecoverFromRagdoll');
    SetCanPlayHitAnim(true);
    SetBehaviorVariable('CriticalStateType', (int)ECST_None);
    GoToStateIfNew('Exploration');
    SetIsInAir(false);
    ResetDeathType();
    ForceSetStat(BCS_Vitality, GetStatMax(BCS_Vitality) * health);
    ForceSetStat(BCS_Air, GetStatMax(BCS_Air));
    ForceSetStat(BCS_Toxicity, 0.0);
    ForceSetStat(BCS_Focus, 0.0);
}

// console: the same as the player menu's entries
exec function coopinvite(user : string)
{
    PartyPlayHere().Invite(user);
}

exec function coopdisband()
{
    PartyPlayHere().Disband();
}
