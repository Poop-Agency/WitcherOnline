// party_two, two bots: partyPlay.ws between two real games. The mover leads.
//   1 the member joins and plays on the leader's difficulty   2 the member falls, the leader helps
//   3 the leader falls, the member helps                      4 both fall: up again, and poorer
//   5 the leader dissolves the party: the member is out, with its own difficulty back
// W3T_HELP=off, the reverse control: the leader stops 16 m short of the member, which must stay down (step 2 fails).
// Each side goes by what the mod tells it of the other. scenarioPhase, scenarioTime, scenarioCount: as in party_play.

// what the mod knows of the other player: "down=true" after its name in StateText
function W3T_MateDown(party : r_PartyPlay) : bool
{
    return StrFindFirst(StrAfterFirst(party.StateText(), " mate="), "down=true") >= 0;
}

// next to the other player, who lies there
function W3T_PlayGoTo(other : r_RemotePlayer)
{
    var pos : Vector;

    pos = other.pos;
    pos.X += 1.0;
    if(W3T_GetEnv("W3T_HELP") == "off")
    {
        pos.X += 15.0;
    }
    thePlayer.Teleport(pos);
    W3T_Log("PLAY goes to " + other.username);
}

function W3T_PartyTwo(bot : W3T_Bot, client : r_MultiplayerClient, players : array<r_RemotePlayer>, leads : bool) : bool
{
    var party : r_PartyPlay;
    var level : int;

    party = PartyPlayHere();
    level = theGame.GetDifficultyLevel();
    if(!bot.ally)
    {
        if(!client.getInGame() || bot.ElapsedS() < 8 || players.Size() < 1)
        {
            return false;
        }
        bot.ally = new W3T_Ally in bot;
        bot.ally.playOwn = level;
        bot.ally.playLowest = theGame.GetLowestDifficultyUsed();
        if(leads)
        {
            theGame.SetDifficultyLevel(level % 4 + 1);
            theGame.OnDifficultyChanged(level % 4 + 1);
        }
        bot.PlayNext("own difficulty " + level + ", leads " + leads);
        return false;
    }
    W3T_Log("PLAY " + bot.scenarioPhase + " t=" + FloatToStringPrec(bot.PlayFor(), 1) + " party=" + client.getInParty() + "/"
        + client.getJoinedParty() + " state=" + NameToString(thePlayer.GetCurrentStateName()) + " " + party.StateText());
    if(players.Size() < 1)
    {
        return W3T_PlayWait(bot, 60, "the other player is gone");
    }
    if(leads)
    {
        return W3T_PartyTwoLeader(bot, party, players[0]);
    }
    return W3T_PartyTwoMember(bot, client, party, players[0], level);
}

function W3T_PartyTwoLeader(bot : W3T_Bot, party : r_PartyPlay, other : r_RemotePlayer) : bool
{
    switch(bot.scenarioPhase)
    {
        case 1:
            if(!W3T_MateDown(party))
            {
                return W3T_PlayWait(bot, 90, "the member never fell");
            }
            W3T_PlayGoTo(other);
            bot.PlayNext("the member is down: this player helps");
            return false;

        case 2:
            if(W3T_MateDown(party))
            {
                return W3T_PlayWait(bot, 10, "next to the member, and it stays down");
            }
            bot.PlayNext("the member is up");
            return false;

        case 3:
            if(bot.PlayFor() < 14)
            {
                return false;
            }
            W3T_PlayKill(bot);
            bot.PlayNext("the leader falls");
            return false;

        case 4:
            return W3T_PlayHelped(bot, party, 15, "the leader is up; the member falls next");

        case 5:
            if(!W3T_MateDown(party))
            {
                return W3T_PlayWait(bot, 40, "the member did not fall again");
            }
            W3T_PlayKillPoorer(bot);
            bot.PlayNext("both down");
            return false;

        case 6:
            return W3T_PlayWiped(bot, party, "up again");

        case 7:
            if(bot.PlayFor() < 12 || W3T_MateDown(party))
            {
                return W3T_PlayWait(bot, 25, "the member stays down after everyone fell");
            }
            party.Disband();
            bot.PlayNext("sent everyone home");
            return false;

        case 8:
            return bot.PlayFor() > 3;
    }
    return false;
}

function W3T_PartyTwoMember(bot : W3T_Bot, client : r_MultiplayerClient, party : r_PartyPlay, other : r_RemotePlayer, level : int) : bool
{
    switch(bot.scenarioPhase)
    {
        case 1:
            client.joinParty(other.username);
            bot.PlayNext("joined " + other.username);
            return false;

        case 2:
            if(level != bot.ally.playOwn % 4 + 1)
            {
                return W3T_PlayWait(bot, 15, "the leader's difficulty did not come: " + level);
            }
            if(bot.PlayFor() < 5)
            {
                return false;
            }
            W3T_PlayKill(bot);
            if(!party.IsDown())
            {
                W3T_FailNow("killed, and not down");
                return false;
            }
            bot.PlayNext("on the leader's difficulty, " + level + "; the member falls");
            return false;

        case 3:
            return W3T_PlayHelped(bot, party, 15, "the member is up; the leader falls next");

        case 4:
            if(!W3T_MateDown(party))
            {
                return W3T_PlayWait(bot, 40, "the leader never fell");
            }
            W3T_PlayGoTo(other);
            bot.PlayNext("the leader is down: this player helps");
            return false;

        case 5:
            if(W3T_MateDown(party))
            {
                return W3T_PlayWait(bot, 10, "next to the leader, and it stays down");
            }
            bot.PlayNext("the leader is up");
            return false;

        case 6:
            if(bot.PlayFor() < 14)
            {
                return false;
            }
            W3T_PlayKillPoorer(bot);
            bot.PlayNext("the member falls, the leader right after");
            return false;

        case 7:
            return W3T_PlayWiped(bot, party, "up again");

        case 8:
            if(client.getInParty() || level != bot.ally.playOwn)
            {
                return W3T_PlayWait(bot, 40, "not sent home: in a party " + client.getInParty() + ", difficulty " + level + ", own " + bot.ally.playOwn);
            }
            if(FactsQuerySum("wo_own_difficulty") != 0 || (int)theGame.GetLowestDifficultyUsed() != bot.ally.playLowest)
            {
                W3T_FailNow("traces of the party's difficulty");
                return false;
            }
            bot.PlayNext("home, on the own difficulty");
            return false;

        case 9:
            return bot.PlayFor() > 3;
    }
    return false;
}

function W3T_PlayKillPoorer(bot : W3T_Bot)
{
    thePlayer.AddMoney(1000);
    bot.ally.playMoney = thePlayer.GetMoney();
    W3T_PlayKill(bot);
}

// down, then helped up by the other player, and well six seconds later
function W3T_PlayHelped(bot : W3T_Bot, party : r_PartyPlay, limit : float, next : string) : bool
{
    var why : string;

    if(party.IsDown())
    {
        return W3T_PlayWait(bot, limit, "down, and not helped");
    }
    if(party.helpedUp != 1 || party.gotUpAlone != 0)
    {
        W3T_FailNow("up, but not by the other player: " + party.StateText());
        return false;
    }
    if(bot.scenarioCount == 0)
    {
        bot.scenarioCount = 1;
        W3T_Log("PLAY helped after " + FloatToStringPrec(bot.PlayFor(), 1) + " s");
        bot.scenarioTime = bot.ElapsedS();
        return false;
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
    bot.PlayNext(next);
    return false;
}

// everyone down: up again by itself, a tenth of the crowns gone
function W3T_PlayWiped(bot : W3T_Bot, party : r_PartyPlay, next : string) : bool
{
    var why : string;
    var lost : int;

    if(party.IsDown())
    {
        return W3T_PlayWait(bot, 12, "everyone down, and nobody back up");
    }
    why = W3T_PlayUp(bot, 0.5);
    if(why != "")
    {
        return W3T_PlayWait(bot, 18, "after everyone fell: " + why);
    }
    lost = bot.ally.playMoney - thePlayer.GetMoney();
    W3T_Log("PLAY everyone fell: " + lost + " of " + bot.ally.playMoney + " crowns gone");
    if(party.wipes != 1 || lost != Min(bot.ally.playMoney / 10, 500))
    {
        W3T_FailNow("wrong price: " + lost + ", wipes " + party.wipes);
        return false;
    }
    bot.PlayNext(next);
    return false;
}

// scenarios about the game's own death
function W3T_FallsOff()
{
    var party : r_PartyPlay;

    party = PartyPlayHere();
    party.fallsOn = false;
}
