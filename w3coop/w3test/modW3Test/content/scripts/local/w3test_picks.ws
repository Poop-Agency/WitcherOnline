// dialog_pick, two bots (dialogPicks.ws): a member's answer in a dialogue. The mover leads. The leader's list has one line
// more in front ("only here"), so the same answer has another number in each game.
//   1 the member picks B: the leader's game takes it, then the member's      2 the same question again: the old pick must not
//   answer it; the leader picks A, the member clicks B before it hears: A for both      3 the leader is not there yet: the
//   member goes on alone after WO_PICK_WAIT, and the leader, once there, takes that answer, which must not come back to the
//   member as an answer to its next question      4 a shop is the member's own: the leader stays where it is
// W3T_PICKS=off, the reverse control: the member's pick stays its own (step 1 fails).

function W3T_PicksShow(choices : array<SSceneChoice>)
{
    W3T_DialogModule().OnDialogChoicesSet(choices, false);
}

// choice B opens a shop; at the same place and with the same words as the plain one
function W3T_ShopChoices(longer : bool) : array<SSceneChoice>
{
    var choices : array<SSceneChoice>;
    var shop : SSceneChoice;

    if(longer)
    {
        choices = W3T_LongerChoices();
    }
    else
    {
        choices = W3T_TestChoices();
    }
    shop = choices[0];
    shop.description = "W3T shop";
    shop.dialogAction = DialogAction_SHOPPING;
    choices.PushBack(shop);
    return choices;
}

function W3T_PicksReady(bot : W3T_Bot, picks : r_DialogPicks) : bool
{
    var coop : r_CoopEnemies;

    if(bot.scenarioFlag)
    {
        return true;
    }
    coop = CoopEnemiesHere();
    picks.on = W3T_GetEnv("W3T_PICKS") != "off";
    coop.SetSceneForTest("w3t\\test_scene.w2scene", true);
    bot.scenarioFlag = true;
    bot.ally = new W3T_Ally in bot;
    bot.PlayNext("in the scene, picks " + picks.on);
    return false;
}

function W3T_PicksLeader(bot : W3T_Bot, client : r_MultiplayerClient, member : r_RemotePlayer) : bool
{
    var picks : r_DialogPicks;
    var none : array<SSceneChoice>;
    var active : bool;

    picks = client.getCoopEnemies().GetDialogPicks();
    if(client.getCoopEnemies().GetRole() != 1 || !W3T_PicksReady(bot, picks))
    {
        return false;
    }
    active = client.hasActiveDialogChoices();
    W3T_Log("PICKS leader " + bot.scenarioPhase + " t=" + FloatToStringPrec(bot.PlayFor(), 1) + " active=" + active + " picks="
        + client.getLastDialogCount() + " accepted=" + bot.acceptedChoice + " " + picks.StateText());
    switch(bot.scenarioPhase)
    {
        case 1:
            if(bot.PlayFor() < 3)
            {
                return false;
            }
            W3T_PicksShow(W3T_LongerChoices());
            bot.PlayNext("asked; the member is to answer");
            return false;

        case 2:
            if(active)
            {
                return W3T_PlayWait(bot, 30, "the member's pick was never taken here");
            }
            if(picks.taken != 1 || bot.acceptedChoice != 2)
            {
                W3T_FailNow("the member picked B, which is choice 2 here; taken " + picks.taken + ", choice " + bot.acceptedChoice);
                return false;
            }
            W3T_PicksShow(W3T_LongerChoices());
            bot.PlayNext("took the member's B; the same question again");
            return false;

        case 3:
            if(!active || picks.taken != 1)
            {
                W3T_FailNow("the member's old pick answered the next question");
                return false;
            }
            if(bot.PlayFor() < 6)
            {
                return false;
            }
            W3T_DialogModule().OnDialogOptionAccepted(1);
            W3T_PicksShow(none);
            bot.PlayNext("the leader picks A, and is then away from the questions");
            return false;

        case 4:
            if(picks.heard < 2)
            {
                return W3T_PlayWait(bot, 30, "the member's pick at the third question was not heard");
            }
            bot.PlayNext("heard the member's pick; late on purpose");
            return false;

        case 5:
            if(bot.PlayFor() < 13)
            {
                return false;
            }
            W3T_PicksShow(W3T_LongerChoices());
            bot.PlayNext("at the third question at last");
            return false;

        case 6:
            if(active)
            {
                return W3T_PlayWait(bot, 4, "the pick made while the leader was behind was not taken");
            }
            if(picks.taken != 2 || bot.acceptedChoice != 2)
            {
                W3T_FailNow("late: taken " + picks.taken + ", choice " + bot.acceptedChoice);
                return false;
            }
            W3T_PicksShow(W3T_ShopChoices(true));
            bot.PlayNext("took it; now a question with a shop");
            return false;

        case 7:
            if(!active || picks.taken != 2 || picks.heard != 2)
            {
                W3T_FailNow("the member's shop reached the leader: " + picks.StateText());
                return false;
            }
            return bot.PlayFor() > 14;
    }
    return false;
}

function W3T_PicksMember(bot : W3T_Bot, client : r_MultiplayerClient, leader : r_RemotePlayer) : bool
{
    var picks : r_DialogPicks;
    var active : bool;

    if(!client.getInParty())
    {
        W3T_Log("PARTY join " + leader.username);
        client.joinParty(leader.username);
        return false;
    }
    picks = client.getCoopEnemies().GetDialogPicks();
    if(!W3T_PicksReady(bot, picks))
    {
        return false;
    }
    active = client.hasActiveDialogChoices();
    W3T_Log("PICKS member " + bot.scenarioPhase + " t=" + FloatToStringPrec(bot.PlayFor(), 1) + " active=" + active + " leader's="
        + leader.lastDialogCount + "/" + leader.prevDialogCount + " leaderActive=" + leader.dialogChoicesActive + " accepted="
        + bot.acceptedChoice + " trace=" + client.dialogSyncTrace + " " + picks.StateText());
    switch(bot.scenarioPhase)
    {
        case 1:
            if(!leader.dialogChoicesActive)
            {
                return W3T_PlayWait(bot, 40, "the leader's question never showed");
            }
            W3T_PicksShow(W3T_TestChoices());
            W3T_DialogModule().OnDialogOptionAccepted(1);
            if(picks.on && !client.hasActiveDialogChoices())
            {
                W3T_FailNow("the pick did not wait for the leader");
                return false;
            }
            bot.PlayNext("picked B");
            return false;

        case 2:
            if(active)
            {
                return W3T_PlayWait(bot, 8, "the pick did not come back from the leader");
            }
            if(leader.lastDialogCount != 1)
            {
                return W3T_PlayWait(bot, 8, "this game went on, and the leader's did not");
            }
            if(picks.alone != 0 || bot.acceptedChoice != 1)
            {
                W3T_FailNow("alone " + picks.alone + ", choice " + bot.acceptedChoice);
                return false;
            }
            W3T_PicksShow(W3T_TestChoices());
            bot.PlayNext("B for both; the same question again");
            return false;

        case 3:
            if(leader.lastDialogCount < 2)
            {
                if(!active)
                {
                    W3T_FailNow("the old pick answered the next question");
                    return false;
                }
                return W3T_PlayWait(bot, 20, "the leader never picked");
            }
            if(active)
            {
                W3T_DialogModule().OnDialogOptionAccepted(1);
                W3T_Log("PICKS member clicks B after the leader's A: still asked " + client.hasActiveDialogChoices());
            }
            bot.PlayNext("the leader has picked A");
            return false;

        case 4:
            if(active)
            {
                return W3T_PlayWait(bot, 5, "the leader's pick was not taken");
            }
            if(bot.acceptedChoice != 0 || picks.asked != 1)
            {
                W3T_FailNow("the leader picked A first, this game took " + bot.acceptedChoice + ", asked " + picks.asked);
                return false;
            }
            if(leader.dialogChoicesActive || bot.PlayFor() < 2)
            {
                return W3T_PlayWait(bot, 10, "the leader is still asked something");
            }
            W3T_PicksShow(W3T_TestChoices());
            W3T_DialogModule().OnDialogOptionAccepted(1);
            bot.PlayNext("A for both; picked B while the leader is behind");
            return false;

        case 5:
            if(active)
            {
                return W3T_PlayWait(bot, 13, "still waiting for a leader who does not come");
            }
            if(bot.PlayFor() < 8 || picks.alone != 1 || bot.acceptedChoice != 1)
            {
                W3T_FailNow("went on after " + FloatToStringPrec(bot.PlayFor(), 1) + " s, " + picks.StateText());
                return false;
            }
            W3T_PicksShow(W3T_ShopChoices(false));
            bot.PlayNext("on alone; the next question holds the same words");
            return false;

        case 6:
            if(!active)
            {
                W3T_FailNow("the leader's late B answered this player's next question");
                return false;
            }
            if(leader.lastDialogCount < 3)
            {
                return W3T_PlayWait(bot, 20, "the leader never took the pick");
            }
            bot.PlayNext("the leader has taken B as well");
            return false;

        case 7:
            if(!active)
            {
                W3T_FailNow("the leader's late B answered this player's next question");
                return false;
            }
            if(bot.PlayFor() < 4)
            {
                return false;
            }
            W3T_DialogModule().OnDialogOptionAccepted(2);
            if(client.hasActiveDialogChoices() || picks.asked != 2)
            {
                W3T_FailNow("the shop waits for the leader");
                return false;
            }
            bot.PlayNext("in the shop");
            return false;

        case 8:
            return bot.PlayFor() > 6;
    }
    return false;
}

// dialog_talk, two bots: the same in a real conversation of the game, with the person at the quest pin W3T_TALK_PIN (or
// W3T_TALK_NPC there, as in talk_probe). Only the member answers, up to three times; the leader's game must take each
// answer and show the same questions. Nothing is saved: the games play on a copy.
// dialog_shared (`shared`): the member speaks to nobody. It stands 6 m away, and the leader's conversation must start for it
// too (coopEnemies.ws, FollowTalk). Both log what the conversation did to their quests and purse.
// W3T_TALKS=off, the reverse control: the member stays outside. W3T_TALKS=gone: as if the person were missing in the member's
// world, where the scene itself is played instead. W3T_TALKS=shop, with
// W3T_TALK_NPC=Shopkeeper: the leader speaks to a merchant, and the member must stay outside.
// With "member" in it (member, member-off, member-gone, member-shop) the member is the one who speaks, and the leader touches
// nothing: it must be brought in. member-gone: the leader must stay outside, so the run fails with "that person is not here".
function W3T_TalkTwo(bot : W3T_Bot, client : r_MultiplayerClient, other : r_RemotePlayer, leads : bool, shared : bool) : bool
{
    var coop : r_CoopEnemies;
    var picks : r_DialogPicks;
    var npc : CNewNPC;
    var spot : Vector;
    var shown : string;
    var index : int;

    coop = client.getCoopEnemies();
    picks = coop.GetDialogPicks();
    if(!leads && !client.getInParty())
    {
        client.joinParty(other.username);
        return false;
    }
    if(!bot.scenarioFlag)
    {
        if((leads && coop.GetRole() != 1) || bot.ElapsedS() < 8)
        {
            return false;
        }
        bot.scenarioFlag = true;
        bot.ally = new W3T_Ally in bot;
        bot.ally.playMoney = thePlayer.GetMoney();
        coop.talksOn = !W3T_TalksIs("off");
        coop.talkerGoneForTest = W3T_TalksIs("gone");
        coop.SetFollowForTest(true);
        W3T_ProbeSnapshot(bot);
        bot.scenarioVec = W3T_TalkPins(W3T_GetEnv("W3T_TALK_PIN"));
        if(shared && leads == W3T_TalksIs("member"))
        {
            bot.scenarioVec += VecFromHeading(0) * 6.0;
        }
        thePlayer.Teleport(bot.scenarioVec);
        bot.PlayNext("goes to the pin");
        return false;
    }
    if(client.hasActiveDialogChoices())
    {
        shown = W3T_TalkChoicesStr(client);
    }
    if(shown != bot.scenarioText)
    {
        bot.scenarioText = shown;
        bot.scenarioValue = bot.ElapsedS();
        W3T_Log("TALK2 choices:" + shown);
    }
    W3T_Log("TALK2 " + bot.scenarioPhase + " scene=" + coop.SceneNow() + " otherActive=" + other.dialogChoicesActive + " asked for="
        + FloatToStringPrec(bot.ElapsedS() - bot.scenarioValue, 1) + " accepted=" + bot.acceptedChoice + " " + picks.StateText());
    switch(bot.scenarioPhase)
    {
        case 1:
            if(shared && leads == W3T_TalksIs("member"))
            {
                if(W3T_TalksIs("shop"))
                {
                    return W3T_StaysOut(bot, coop, other);
                }
                if(coop.SceneNow() != "")
                {
                    W3T_Log("TALK2 brought in: " + coop.SceneNow() + ", the leader's " + coop.LeaderSceneSeen() + ", by " + coop.lastFollowInput);
                    bot.PlayNext("in the leader's conversation");
                    return false;
                }
                if(coop.PlayerInScene(other.username))
                {
                    if(bot.scenarioCount == 0)
                    {
                        bot.scenarioCount = 1;
                        bot.scenarioTime = bot.ElapsedS();
                    }
                    return W3T_PlayWait(bot, 8, "the other player talks, and this one hears nothing: " + coop.lastFollowFault);
                }
                W3T_HoldAt(bot.scenarioVec);
                return W3T_PlayWait(bot, 60, "the leader never talked to anyone");
            }
            W3T_HoldAt(bot.scenarioVec);
            if(bot.PlayFor() < 14 || (!shared && !leads && !coop.PlayerInScene(other.username)))
            {
                return W3T_PlayWait(bot, 45, "the leader never talked to anyone");
            }
            npc = W3T_TalkTarget(W3T_GetEnv("W3T_TALK_NPC"));
            if(!npc)
            {
                W3T_FailNow("nobody here to talk to");
                return false;
            }
            spot = npc.GetWorldPosition() + VecFromHeading(npc.GetHeading()) * 1.6;
            thePlayer.TeleportWithRotation(spot, VecToRotation(npc.GetWorldPosition() - spot));
            if(shared)
            {
                npc.OnInteraction("Talk", thePlayer);   // what the talk key does
                bot.PlayNext("talks to " + npc.GetDisplayName());
                return false;
            }
            bot.PlayNext("talks to " + npc.GetDisplayName() + ": " + npc.PlayDialog());
            return false;

        case 2:
            if(picks.alone > 0)
            {
                W3T_FailNow("the leader did not take the answer: " + picks.StateText());
                return false;
            }
            if(W3T_TalksIs("shop"))
            {
                return bot.PlayFor() > 16;
            }
            if(leads)
            {
                if(picks.taken >= 1 && (coop.SceneNow() == "" || picks.taken >= 3))
                {
                    bot.PlayNext("took " + picks.taken + " answers of the member's");
                }
                return W3T_PlayWait(bot, 150, "took " + picks.taken + " answers");
            }
            if(picks.asked >= 1 && (coop.SceneNow() == "" || picks.asked >= 3) && !client.hasActiveDialogChoices())
            {
                bot.PlayNext("answered " + picks.asked + " times, last with " + bot.acceptedChoice);
                return false;
            }
            if(shown != "" && !picks.IsHolding() && other.dialogChoicesActive && bot.ElapsedS() - bot.scenarioValue > 2.5)
            {
                index = W3T_TalkAnswer(client.getDialogChoices(), picks.asked);
                if(index < 0)
                {
                    W3T_Log("TALK2 only answers of its own are left");
                    return picks.asked >= 1;
                }
                W3T_TalkPick(index);
                W3T_Log("TALK2 member clicks [" + index + "], still asked " + client.hasActiveDialogChoices());
            }
            return W3T_PlayWait(bot, 150, "asked " + picks.asked);

        case 3:
            if(bot.PlayFor() < 8)
            {
                return false;
            }
            W3T_ProbeDiff(bot, "the conversation");
            W3T_Log("TALK2 crowns " + (thePlayer.GetMoney() - bot.ally.playMoney) + ", scene now '" + coop.SceneNow() + "'");
            return true;
    }
    return false;
}

// what this run of dialog_shared is about: words of W3T_TALKS, as in "member-shop"
function W3T_TalksIs(word : string) : bool
{
    return StrFindFirst(W3T_GetEnv("W3T_TALKS"), word) >= 0;
}

// dialog_shared with W3T_TALKS=shop, member: 12 s of the leader at a counter, and nothing here
function W3T_StaysOut(bot : W3T_Bot, coop : r_CoopEnemies, leader : r_RemotePlayer) : bool
{
    if(coop.SceneNow() != "")
    {
        W3T_FailNow("brought into the other player's shop: " + coop.SceneNow());
        return false;
    }
    if(!coop.PlayerInScene(leader.username))
    {
        bot.scenarioTime = bot.ElapsedS();
        return false;
    }
    W3T_Log("TALK2 outside: " + coop.lastFollowFault);
    return bot.PlayFor() > 12 && StrFindFirst(coop.lastFollowFault, "shop") >= 0;
}

// an answer that is the party's: another one each time, the last that qualifies when there are fewer
function W3T_TalkAnswer(choices : array<SSceneChoice>, skip : int) : int
{
    var i, best : int;

    best = -1;
    for(i = 0; i < choices.Size(); i += 1)
    {
        if(!choices[i].disabled && !WO_IsOwnBusiness(choices[i].dialogAction))
        {
            best = i;
            skip -= 1;
            if(skip < 0)
            {
                break;
            }
        }
    }
    return best;
}
