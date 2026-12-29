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
