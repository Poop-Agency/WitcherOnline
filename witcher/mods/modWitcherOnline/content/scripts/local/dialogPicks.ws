// Any player of a party can pick the answer in a dialogue (issue #27). The leader's world stays the authority: a member's
// click is held, asked of the leader's game, taken there as if the leader had clicked, and comes back to everyone the way the
// leader's own picks do (client.ws, updateWorldSync). So the first to click is followed, and two at once cannot part ways.
//   dp <count> <leader> <pick> <choices> <mark> <leader's picks seen> <scene>     <pick> -1: nothing asked
// <mark> is choiceMark of the answer. An ask made before the leader's latest pick is void: that question is answered.

// a member goes on by itself when the leader's game has not taken its pick after this long (s)
function WO_PICK_WAIT() : float { return 10.0; }
// a leader who reaches the question later still takes a pick this old (s)
function WO_PICK_KEEP() : float { return 20.0; }
// the picked answer stands alone on the leader's screen for this long (s)
function WO_PICK_SHOW() : float { return 0.7; }

class r_DialogAsk
{
    public var user : string;
    public var count : int;
    public var index : int;
    public var choices : int;
    public var mark : string;
    public var after : int;
    public var scene : string;
    public var heardAt : float;
}

class r_DialogPicks
{
    public var on : bool;
    default on = true;

    // a member's
    private var holding : bool;
    private var heldIndex : int;
    private var heldSet : int;
    private var heldAt : float;
    private var passing : bool;      // the held pick goes on without the leader
    private var asking : string;     // the ask on the wire; "" for none
    private var askedAt : float;
    private var sentAt : float;
    private var sent : int;
    private var aloneMark : string;  // what this player went on with alone, and the leader's picks seen by then
    private var aloneAfter : int;

    // the leader's
    private var asks : array<r_DialogAsk>;      // in the order they came; one per member
    private var taking : bool;
    private var takeIndex : int;
    private var takeSet : int;
    private var takeAt : float;

    // for the tests
    public var asked, heard, taken, alone : int;

    public function Tick(now : float)
    {
        var client : r_MultiplayerClient;

        client = theGame.r_getMultiplayerClient();
        if(holding && (!client.hasActiveDialogChoices() || client.getDialogChoiceSetId() != heldSet))
        {
            holding = false;
        }
        if(holding && (now - heldAt >= WO_PICK_WAIT() || !client.getInParty()))
        {
            GoOnAlone(client);
        }
        SkipOwnAnswer(client);
        SendAsk(now);
        TickLeader(client, now);
    }

    // ---------------------------------------------------------------- a member's

    // The player clicked an answer. True: it waits for the leader, and the game must not have it yet.
    public function Holds(index : int) : bool
    {
        var client : r_MultiplayerClient;
        var coop : r_CoopEnemies;
        var leader : r_RemotePlayer;
        var choices : array<SSceneChoice>;

        client = theGame.r_getMultiplayerClient();
        if(!on || passing || client.isApplyingSyncedDialogChoice() || !client.getInParty() || !client.hasActiveDialogChoices())
        {
            return false;
        }
        choices = client.getDialogChoices();
        if(index < 0 || index >= choices.Size())
        {
            return false;
        }
        if(choices[index].disabled || WO_IsOwnBusiness(choices[index].dialogAction))
        {
            return false;
        }
        leader = mpghosts_getPlayer(client.getJoinedParty());
        if(!leader)
        {
            return false;
        }
        if(!client.isRemotePlayerCloseForDialogSync(leader))
        {
            return false;
        }
        if(holding)
        {
            return true;
        }
        if(leader.lastDialogCount > 0 && leader.lastDialogCount != leader.prevDialogCount && client.pickedHere(leader) >= 0)
        {
            return true;   // the leader was first; that pick is about to be taken here
        }
        coop = client.getCoopEnemies();
        if((coop.SceneNow() == "" || coop.SceneNow() != coop.LeaderSceneSeen())
            && !(leader.dialogChoicesActive && client.choicesAlike(leader.dialogChoices)))
        {
            return false;   // the leader is not in this conversation
        }
        holding = true;
        heldIndex = index;
        heldSet = client.getDialogChoiceSetId();
        heldAt = WO_Now();
        if(sent == 0)
        {
            sent = RandRange(1000000, 1);   // a game started again does not repeat the counts of its last run
        }
        sent += 1;
        asked += 1;
        askedAt = heldAt;
        aloneAfter = leader.lastDialogCount;
        asking = CoopEncode(client.getJoinedParty()) + " " + index + " " + choices.Size() + " "
            + client.choiceMark(choices[index].description) + " " + aloneAfter + " " + CoopEncode(coop.SceneNow());
        aloneMark = "";
        sentAt = -999;
        SendAsk(heldAt);
        client.getDialogModule().WO_ShowOnlySelectedDialogChoice(index);
        WO_PartyLog("PICK asked the leader for answer " + index);
        return true;
    }

    // the pick that has just come from the leader is the one this player clicked: no need to show it once more
    public function IsHeld(index : int) : bool
    {
        return holding && index == heldIndex;
    }

    public function IsHolding() : bool
    {
        return holding;
    }

    private function GoOnAlone(client : r_MultiplayerClient)
    {
        var choices : array<SSceneChoice>;

        holding = false;
        alone += 1;
        choices = client.getDialogChoices();
        aloneMark = client.choiceMark(choices[heldIndex].description);
        WO_PartyLog("PICK the leader took nothing: on with answer " + heldIndex);
        passing = true;
        client.getDialogModule().OnDialogOptionAccepted(heldIndex);
        passing = false;
    }

    // The leader reached the question late and took this player's answer: it is not an answer to what is asked here now
    // (many conversations come back to the same list).
    private function SkipOwnAnswer(client : r_MultiplayerClient)
    {
        var leader : r_RemotePlayer;

        if(aloneMark == "")
        {
            return;
        }
        leader = mpghosts_getPlayer(client.getJoinedParty());
        if(!leader || !client.getInParty())
        {
            aloneMark = "";
            return;
        }
        if(leader.lastDialogCount == aloneAfter)
        {
            return;
        }
        if(leader.lastDialogIndex >= 0 && leader.lastDialogIndex < leader.dialogChoices.Size())
        {
            if(leader.dialogChoices[leader.lastDialogIndex].mark == aloneMark)
            {
                leader.prevDialogCount = leader.lastDialogCount;
            }
        }
        aloneMark = "";
    }

    private function SendAsk(now : float)
    {
        if(asking == "")
        {
            return;
        }
        if(now - askedAt > WO_PICK_KEEP())
        {
            asking = "";
            sent += 1;
            WO_Send("coop dp " + sent + " - -1 0 - 0 -");   // the server repeats the last message it has: not an old ask
            return;
        }
        if(now - sentAt >= 1.0)
        {
            sentAt = now;
            WO_Send("coop dp " + sent + " " + asking);
        }
    }

    // ---------------------------------------------------------------- the leader's

    public function OnAsk(sender : string, count : int)
    {
        var client : r_MultiplayerClient;
        var member : r_RemotePlayer;
        var ask : r_DialogAsk;
        var i, n : int;

        if(!on || count < 8)
        {
            return;
        }
        client = theGame.r_getMultiplayerClient();
        if(client.getInParty() || CoopDecode(WO_Str(2)) != client.getUsername())
        {
            return;
        }
        member = mpghosts_getPlayer(sender);
        if(!member)
        {
            return;
        }
        if(!member.inParty || member.joinedParty != client.getUsername())
        {
            return;
        }
        n = StringToInt(WO_Str(1), 0);
        for(i = 0; i < asks.Size(); i += 1)
        {
            if(asks[i].user == sender)
            {
                if(asks[i].count == n)
                {
                    return;
                }
                asks.Erase(i);
                break;
            }
        }
        ask = new r_DialogAsk in this;
        ask.user = sender;
        ask.count = n;
        ask.index = StringToInt(WO_Str(3), -1);
        ask.choices = StringToInt(WO_Str(4), 0);
        ask.mark = WO_Str(5);
        ask.after = StringToInt(WO_Str(6), 0);
        ask.scene = CoopDecode(WO_Str(7));
        ask.heardAt = WO_Now();
        asks.PushBack(ask);
        heard += 1;
    }

    private function TickLeader(client : r_MultiplayerClient, now : float)
    {
        var i, index : int;

        if(taking)
        {
            // the leader's own click, or the end of the question, comes before a member's pick
            if(!client.hasActiveDialogChoices() || client.getDialogChoiceSetId() != takeSet)
            {
                taking = false;
                client.clearDialogPickAlert();
            }
            else if(now >= takeAt)
            {
                taking = false;
                taken += 1;
                client.clearDialogPickAlert();
                client.getDialogModule().OnDialogOptionAccepted(takeIndex);
            }
            return;
        }
        if(client.getInParty() || !client.hasActiveDialogChoices())
        {
            return;
        }
        for(i = 0; i < asks.Size(); i += 1)
        {
            index = AnswerFor(client, asks[i], now);
            if(index >= 0)
            {
                taking = true;
                takeIndex = index;
                takeSet = client.getDialogChoiceSetId();
                takeAt = now + WO_PICK_SHOW();
                client.getDialogModule().OnDialogOptionSelected(index);
                client.getDialogModule().WO_ShowOnlySelectedDialogChoice(index);
                client.showDialogPickAlert(asks[i].user + " " + WO_Text(2111114296), false);
                WO_PartyLog("PICK " + asks[i].user + " picks answer " + index);
                return;
            }
        }
    }

    // which of the answers shown here a member asks for; -1 for none
    private function AnswerFor(client : r_MultiplayerClient, ask : r_DialogAsk, now : float) : int
    {
        var choices : array<SSceneChoice>;
        var member : r_RemotePlayer;
        var scene : string;
        var i : int;

        if(ask.index < 0 || now - ask.heardAt > WO_PICK_KEEP() || ask.after != client.getLastDialogCount())
        {
            return -1;
        }
        member = mpghosts_getPlayer(ask.user);
        if(!member)
        {
            return -1;
        }
        if(!client.isRemotePlayerCloseForDialogSync(member))
        {
            return -1;
        }
        choices = client.getDialogChoices();
        scene = client.getCoopEnemies().SceneNow();
        // the same place in lists of the same length: the same words, or the same scene in another language
        if(ask.choices == choices.Size() && ask.index < choices.Size())
        {
            if(client.choiceMark(choices[ask.index].description) == ask.mark || (scene != "" && scene == ask.scene
                && StrBeforeFirst(ask.mark, ":") != StrBeforeFirst(client.choiceMark(""), ":")))
            {
                return Pickable(choices, ask.index);
            }
        }
        // one of the lists has a line more: the words alone, in one and the same scene
        if(scene == "" || scene != ask.scene)
        {
            return -1;
        }
        for(i = 0; i < choices.Size(); i += 1)
        {
            if(client.choiceMark(choices[i].description) == ask.mark)
            {
                return Pickable(choices, i);
            }
        }
        return -1;
    }

    private function Pickable(choices : array<SSceneChoice>, index : int) : int
    {
        if(choices[index].disabled)
        {
            return -1;
        }
        return index;
    }

    public function StateText() : string
    {
        return "holding=" + holding + " asked=" + asked + " alone=" + alone + " heard=" + heard + " taking=" + taking + " taken=" + taken;
    }
}

// Answers that open a player's own shop, bench or game, or end the talk for them: a member's stays a member's, as before.
function WO_IsOwnBusiness(action : EDialogActionIcon) : bool
{
    switch(action)
    {
        case DialogAction_SHOPPING:
        case DialogAction_CRAFTING:
        case DialogAction_SMITH:
        case DialogAction_ARMORER:
        case DialogAction_RUNESMITH:
        case DialogAction_TEACHER:
        case DialogAction_HAIRCUT:
        case DialogAction_SHAVING:
        case DialogAction_STORAGE:
        case DialogAction_GAME_CARDS:
        case DialogAction_EXIT:
            return true;
    }
    return false;
}
