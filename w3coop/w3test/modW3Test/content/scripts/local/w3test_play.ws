// party_play, one bot: the leader's difficulty, falls, invitations and the leader sending everyone home (partyPlay.ws),
// against Ally, a party member the harness plays (run_test.py, FakeAlly). The bot says what Ally does:
//   ALLY head=<party> difficulty=<n> down=<0/1> fall=<n> helps=<user> helpsFall=<n> invites=<user> invitation=<n>
//        disbanded=<n> away=<m>
// W3T_FALLS=off, the reverse control: a death has to be the game's own. W3T_PLAY_FROM=help goes straight to step 10.
// scenarioPhase: the step under way; scenarioTime: since when; scenarioCount: tries within it.

class W3T_Ally
{
    public var head : string;
    public var difficulty, down, fall, helpsFall, invitation, disbanded, away : int;
    public var helps, invites : string;

    public var playOwn, playLowest : int;   // this save's own difficulty, and the lowest it has seen
    public var playMoney : int;
    public var playSword : bool;
    public var deathScreens : int;          // times the game's own death screen came up

    default head = "Ally";
    default helps = "-";
    default invites = "-";
    default away = 30;

    public function Say()
    {
        W3T_Log("ALLY head=" + head + " difficulty=" + difficulty + " down=" + down + " fall=" + fall + " helps=" + helps
            + " helpsFall=" + helpsFall + " invites=" + invites + " invitation=" + invitation + " disbanded=" + disbanded
            + " away=" + away);
    }
}

function W3T_PlayKill(bot : W3T_Bot)
{
    var item : SItemUniqueId;

    bot.ally.playSword = thePlayer.GetInventory().GetItemEquippedOnSlot(EES_SilverSword, item);
    thePlayer.SetImmortalityMode(AIM_None, AIC_Cheat, true);
    thePlayer.SetImmortalityMode(AIM_None, AIC_Default, true);
    thePlayer.Kill('W3Test', true);
    W3T_Log("PLAY killed: alive=" + thePlayer.IsAlive() + " " + PartyPlayHere().StateText());
}

function W3T_PlayHurt(amount : float) : float
{
    var action : W3DamageAction;
    var before : float;

    before = thePlayer.GetStat(BCS_Vitality);
    action = new W3DamageAction in theGame;
    action.Initialize(NULL, thePlayer, NULL, "W3Test", EHRT_None, CPS_Undefined, false, false, false, true);
    action.AddDamage(theGame.params.DAMAGE_NAME_DIRECT, amount);
    theGame.damageMgr.ProcessAction(action);
    delete action;
    return before - thePlayer.GetStat(BCS_Vitality);
}

// back on one's feet as a player should be: alive, able to act, sword back on
function W3T_PlayUp(bot : W3T_Bot, health : float) : string
{
    var item : SItemUniqueId;
    var stance : name;

    stance = thePlayer.GetCurrentStateName();
    if(!thePlayer.IsAlive())
    {
        return "not alive";
    }
    if(AbsF(thePlayer.GetHealthPercents() - health) > 0.1)
    {
        return "health " + FloatToStringPrec(thePlayer.GetHealthPercents(), 2) + ", not " + FloatToStringPrec(health, 2);
    }
    if(!thePlayer.IsActionAllowed(EIAB_Movement) || !thePlayer.IsActionAllowed(EIAB_LightAttacks))
    {
        return "still blocked: movement " + thePlayer.IsActionAllowed(EIAB_Movement) + ", attacks " + thePlayer.IsActionAllowed(EIAB_LightAttacks);
    }
    if(stance == 'Death' || stance == 'Unconscious')
    {
        return "in state " + NameToString(stance);
    }
    if(bot.ally.playSword && !thePlayer.GetInventory().GetItemEquippedOnSlot(EES_SilverSword, item))
    {
        return "the silver sword is gone";
    }
    if(thePlayer.IsRagdolled())
    {
        return "still a rag doll";
    }
    if(theGame.HasBlackscreenRequested() || theGame.IsBlackscreen())
    {
        return "a black screen";
    }
    return "";
}

function W3T_PartyPlay(bot : W3T_Bot, client : r_MultiplayerClient) : bool
{
    var party : r_PartyPlay;
    var level : int;
    var why : string;
    var lost : float;

    party = PartyPlayHere();
    level = theGame.GetDifficultyLevel();
    if(!bot.ally)
    {
        if(!client.getInGame() || bot.ElapsedS() < 8)
        {
            return false;
        }
        bot.ally = new W3T_Ally in bot;
        bot.ally.playOwn = level;
        bot.ally.playLowest = theGame.GetLowestDifficultyUsed();
        // two different from this one, one after the other
        bot.ally.difficulty = level % 4 + 1;
        party.fallsOn = W3T_GetEnv("W3T_FALLS") != "off";
        bot.PlayNext("Ally appears");
        return false;
    }
    W3T_Log("PLAY " + bot.scenarioPhase + " t=" + FloatToStringPrec(bot.PlayFor(), 1) + " party=" + client.getInParty() + "/"
        + client.getJoinedParty() + " state=" + NameToString(thePlayer.GetCurrentStateName()) + " " + party.StateText());

    switch(bot.scenarioPhase)
    {
        case 1:
            if(!W3T_KnowsPlayer(client, "Ally") || bot.PlayFor() < 3)
            {
                return W3T_PlayWait(bot, 20, "Ally never appeared");
            }
            client.joinParty("Ally");
            bot.PlayNext("joined Ally: its difficulty, " + bot.ally.difficulty + ", in place of " + level);
            return false;

        case 2:
            if(level != bot.ally.difficulty)
            {
                return W3T_PlayWait(bot, 6, "the leader's difficulty did not come");
            }
            if((int)theGame.GetLowestDifficultyUsed() != bot.ally.playLowest || FactsQuerySum("wo_own_difficulty") != bot.ally.playOwn * 10 + bot.ally.playLowest)
            {
                W3T_FailNow("own difficulty not kept: lowest " + (int)theGame.GetLowestDifficultyUsed() + ", fact " + FactsQuerySum("wo_own_difficulty"));
                return false;
            }
            bot.ally.difficulty = level % 4 + 1;
            bot.PlayNext("the leader changes it to " + bot.ally.difficulty);
            return false;

        case 3:
            if(level != bot.ally.difficulty)
            {
                return W3T_PlayWait(bot, 6, "the leader's new difficulty did not come");
            }
            if(W3T_GetEnv("W3T_PLAY_FROM") == "help")
            {
                bot.ally.down = 1;
                bot.ally.fall = 1;
                bot.ally.away = 1;
                bot.scenarioPhase = 9;
                bot.PlayNext("straight to it: Ally lies 1 m away, this player helps");
                return false;
            }
            W3T_PlayKill(bot);
            if(W3T_GetEnv("W3T_FALLS") == "off")
            {
                bot.PlayNext("falls off: the game's own death screen must come");
                return false;
            }
            bot.PlayNext("a fall, Ally 30 m away");
            return false;

        case 4:
            if(W3T_GetEnv("W3T_FALLS") == "off")
            {
                if(party.IsDown())
                {
                    W3T_FailNow("down although falls are off");
                }
                return W3T_PlayWait(bot, 25, "no death screen came");
            }
            if(!party.IsDown() || bot.ally.deathScreens > 0)
            {
                W3T_FailNow("not lying there waiting: down=" + party.IsDown() + " death screens=" + bot.ally.deathScreens);
                return false;
            }
            if(bot.PlayFor() < 8)
            {
                return false;
            }
            bot.ally.helps = client.getUsername();
            bot.ally.helpsFall = 1;
            bot.PlayNext("Ally helps");
            return false;

        case 5:
            if(party.IsDown())
            {
                return W3T_PlayWait(bot, 4, "helped, and still down");
            }
            if(bot.scenarioCount == 0)
            {
                bot.scenarioCount = 1;
                lost = W3T_PlayHurt(200);
                W3T_Log("PLAY hurt while safe=" + party.IsSafe() + ": lost " + FloatToStringPrec(lost, 0));
                if(party.IsSafe() && lost > 1)
                {
                    W3T_FailNow("hurt right after getting up");
                    return false;
                }
            }
            if(bot.PlayFor() < 6)
            {
                return false;
            }
            why = W3T_PlayUp(bot, 0.5);
            if(why != "")
            {
                return W3T_PlayWait(bot, 9, "after help: " + why);
            }
            lost = W3T_PlayHurt(200);
            W3T_Log("PLAY hurt later: lost " + FloatToStringPrec(lost, 0));
            if(lost < 1)
            {
                W3T_FailNow("nothing hurts this player any more");
                return false;
            }
            bot.ally.helps = "-";
            bot.PlayNext("up; 6 s until the next fall");
            return false;

        case 6:
            if(bot.PlayFor() < 6)
            {
                return false;
            }
            W3T_PlayKill(bot);
            bot.PlayNext("a fall nobody helps with");
            return false;

        case 7:
            if(party.IsDown())
            {
                if(bot.PlayFor() > 33)
                {
                    W3T_FailNow("still down after 33 s");
                }
                return false;
            }
            if(bot.scenarioCount == 0)
            {
                if(bot.PlayFor() < 28 || party.gotUpAlone != 1)
                {
                    W3T_FailNow("up after " + FloatToStringPrec(bot.PlayFor(), 1) + " s, alone " + party.gotUpAlone);
                    return false;
                }
                bot.scenarioCount = 1;
            }
            why = W3T_PlayUp(bot, 0.25);
            if(why != "")
            {
                return W3T_PlayWait(bot, 38, "alone: " + why);
            }
            bot.PlayNext("up alone; then both fall");
            return false;

        case 8:
            if(bot.PlayFor() < 11)
            {
                return false;
            }
            thePlayer.AddMoney(1000);
            bot.ally.playMoney = thePlayer.GetMoney();
            bot.ally.down = 1;
            bot.ally.fall = 1;
            W3T_PlayKill(bot);
            bot.PlayNext("everyone is down, " + bot.ally.playMoney + " crowns");
            return false;

        case 9:
            if(party.IsDown())
            {
                return W3T_PlayWait(bot, 9, "everyone down, and nobody back up");
            }
            why = W3T_PlayUp(bot, 0.5);
            if(why != "")
            {
                return W3T_PlayWait(bot, 14, "after everyone fell: " + why);
            }
            level = bot.ally.playMoney - thePlayer.GetMoney();
            W3T_Log("PLAY everyone fell: " + level + " of " + bot.ally.playMoney + " crowns gone");
            if(party.wipes != 1 || level != Min(bot.ally.playMoney / 10, 500))
            {
                W3T_FailNow("wrong price: " + level + ", wipes " + party.wipes);
                return false;
            }
            bot.ally.away = 1;
            bot.PlayNext("Ally lies 1 m away: this player helps");
            return false;

        case 10:
            if(StrFindFirst(party.StateText(), "helps=Ally") < 0)
            {
                return W3T_PlayWait(bot, 9, "3 s next to a fallen friend, and no help");
            }
            if(bot.PlayFor() < 2.5)
            {
                W3T_FailNow("helped after only " + FloatToStringPrec(bot.PlayFor(), 1) + " s");
                return false;
            }
            bot.ally.down = 0;
            bot.ally.away = 30;
            bot.ally.disbanded = 1;
            bot.PlayNext("Ally is up and sends everyone home: out of the party, own difficulty back");
            return false;

        case 11:
            if(client.getInParty() || level != bot.ally.playOwn)
            {
                return W3T_PlayWait(bot, 6, "sent home: in a party " + client.getInParty() + ", difficulty " + level + ", own " + bot.ally.playOwn);
            }
            if(FactsQuerySum("wo_own_difficulty") != 0 || (int)theGame.GetLowestDifficultyUsed() != bot.ally.playLowest)
            {
                W3T_FailNow("traces of the party's difficulty: fact " + FactsQuerySum("wo_own_difficulty") + ", lowest " + (int)theGame.GetLowestDifficultyUsed());
                return false;
            }
            if(bot.PlayFor() < 4)
            {
                return false;
            }
            bot.ally.invites = client.getUsername();
            bot.ally.invitation = 1;
            bot.PlayNext("Ally invites; the bot answers yes");
            return false;

        case 12:
            if(!client.getInParty() || client.getJoinedParty() != "Ally")
            {
                return W3T_PlayWait(bot, 15, "invited, and not in the party");
            }
            if(party.toldFar > 0)
            {
                W3T_FailNow("told it is far from a leader 30 m away");
                return false;
            }
            bot.ally.away = 150;
            bot.PlayNext("the leader goes 150 m away: this player is told, once");
            return false;

        case 13:
            if(party.toldFar < 1)
            {
                return W3T_PlayWait(bot, 12, "150 m from the leader, and not told");
            }
            if(party.toldFar > 1)
            {
                W3T_FailNow("told " + party.toldFar + " times");
                return false;
            }
            return bot.PlayFor() > 12;
    }
    return false;
}

function W3T_PlayWait(bot : W3T_Bot, limit : float, why : string) : bool
{
    if(bot.PlayFor() > limit)
    {
        W3T_FailNow("step " + bot.scenarioPhase + ": " + why);
    }
    return false;
}

// The game's own death screen: with W3T_FALLS=off it is what the scenario waits for, otherwise a fault. True: handled.
function W3T_PlayDeathScreen() : bool
{
    var bot : W3T_Bot;

    bot = theGame.w3t_bot;
    if(!bot || (W3T_CurrentScenario() != "party_play" && W3T_CurrentScenario() != "party_two"))
    {
        return false;
    }
    if(bot.ally)
    {
        bot.ally.deathScreens = bot.ally.deathScreens + 1;
    }
    if(W3T_GetEnv("W3T_FALLS") == "off")
    {
        W3T_Log("PASS condition met at t=" + FloatToStringPrec(bot.ElapsedS(), 1) + " scenario=party_play");
    }
    else
    {
        W3T_FailNow("the death screen of the game came up");
    }
    return true;
}
