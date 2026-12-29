// finisher_seen, two bots (finishers.ws): the leader kills a bandit with a finisher (W3T_FINISHER, man_finisher_01_rp
// unless set) and the member has to see both halves of it, then a body on the ground.
// W3T_FINISHERS=off, the reverse control: the copy dies at once and the member fails, having seen no finisher.
// scenarioPhase: leader 1 bandit ready, 2 struck, 3 dead; member 1 in the party, 2 playing, 3 over.

function W3T_FinisherLeader(bot : W3T_Bot, coop : r_CoopEnemies, member : r_RemotePlayer) : bool
{
    var npc : CNewNPC;
    var item : SItemUniqueId;

    coop.GetFinishers().on = W3T_GetEnv("W3T_FINISHERS") != "off";
    if(bot.scenarioCount == 0)
    {
        W3T_EnemyAttacksLeader(bot, coop, member, "gameplay\community\community_npcs\nml\regular\baron_bandit_strong_sword.w2ent");
        bot.scenarioFrom.X = bot.ElapsedS();
        return false;
    }
    npc = (CNewNPC)bot.scenarioEntity;
    if(bot.scenarioPhase == 0)
    {
        if(bot.ElapsedS() - bot.scenarioFrom.X < 6)
        {
            return false;   // the member needs a moment to copy it
        }
        thePlayer.forceFinisher = true;
        thePlayer.forceFinisherAnimName = 'man_finisher_01_rp';
        if(W3T_GetEnv("W3T_FINISHER") != "")
        {
            thePlayer.forceFinisherAnimName = WO_ToName(W3T_GetEnv("W3T_FINISHER"));
        }
        npc.SetAttitude(thePlayer, AIA_Hostile);
        npc.SetHealthPerc(0.01);
        bot.scenarioPhase = 1;
        W3T_Log("FIN leader strikes, finisher " + NameToString(thePlayer.forceFinisherAnimName));
    }
    if(npc.IsAlive())
    {
        if(bot.ElapsedS() - bot.scenarioFrom.X > 60)
        {
            W3T_FailNow("the bandit would not die");
            return false;
        }
        W3T_SwingAt(bot, npc);
        return false;
    }
    if(bot.scenarioPhase == 1)
    {
        bot.scenarioPhase = 2;
        bot.scenarioFrom.Y = bot.ElapsedS();
        W3T_Log("FIN leader the bandit is dead; automatic finisher " + npc.HasAbility('ForceFinisher'));
    }
    W3T_Log("FIN leader t=" + FloatToStringPrec(bot.ElapsedS() - bot.scenarioFrom.Y, 2) + " finishing=" + thePlayer.isInFinisher
        + " begun=" + coop.GetFinishers().started + " told=" + coop.GetFinishers().told
        + " apart=" + FloatToStringPrec(VecDistance(thePlayer.GetWorldPosition(), npc.GetWorldPosition()), 2) + " "
        + coop.BodyStateOf(npc) + " wounded=" + W3T_Wounded(npc));
    if(bot.ElapsedS() - bot.scenarioFrom.Y < 9)
    {
        return false;
    }
    thePlayer.forceFinisher = false;
    if(coop.GetFinishers().on && coop.GetFinishers().started != 1)
    {
        W3T_FailNow("finishers begun: " + coop.GetFinishers().started);
        return false;
    }
    return true;
}

function W3T_Wounded(npc : CNewNPC) : string
{
    var dc : CDismembermentComponent;

    dc = (CDismembermentComponent)npc.GetComponentByClassName('CDismembermentComponent');
    if(!dc)
    {
        return "none";
    }
    return NameToString(dc.GetVisibleWoundName());
}

function W3T_FinisherMember(bot : W3T_Bot, client : r_MultiplayerClient, coop : r_CoopEnemies, leader : r_RemotePlayer) : bool
{
    var npc : CNewNPC;
    var finishers : r_CoopFinishers;
    var apart, up : float;

    finishers = coop.GetFinishers();
    finishers.on = W3T_GetEnv("W3T_FINISHERS") != "off";
    if(!client.getInParty())
    {
        W3T_Log("PARTY join " + leader.username);
        thePlayer.SetImmortalityMode(AIM_Invulnerable, AIC_Cheat, true);
        client.joinParty(leader.username);
        bot.scenarioPhase = 1;
        return false;
    }
    if(!bot.scenarioEntity)
    {
        if(coop.PuppetCount() > 0)
        {
            if(coop.PuppetAt(0).IsHuman())
            {
                bot.scenarioEntity = coop.PuppetAt(0);
            }
        }
        return false;
    }
    npc = (CNewNPC)bot.scenarioEntity;
    if(bot.scenarioPhase < 2 && npc.IsAlive() && finishers.played == 0)
    {
        return false;
    }
    if(bot.scenarioPhase < 2)
    {
        bot.scenarioPhase = 2;
        bot.scenarioFrom.Y = bot.ElapsedS();
        bot.scenarioValue = 0;
    }
    up = StringToFloat(StrBeforeFirst(StrAfterFirst(coop.BodyStateOf(npc), "up="), " "), -9);
    apart = VecDistance(leader.ghost.GetWorldPosition(), npc.GetWorldPosition());
    W3T_Log("FIN member t=" + FloatToStringPrec(bot.ElapsedS() - bot.scenarioFrom.Y, 2) + " played=" + finishers.played
        + " apart=" + FloatToStringPrec(apart, 2) + " " + coop.BodyStateOf(npc) + " wounded=" + W3T_Wounded(npc)
        + " free=" + thePlayer.IsActionAllowed(EIAB_Movement));
    if(finishers.played == 0)
    {
        W3T_FailNow("the copy died with no finisher: " + finishers.lastRefused);
        return false;
    }
    if(npc.IsAlive())
    {
        bot.scenarioFrom.Z = bot.ElapsedS();
        bot.scenarioValue = MaxF(bot.scenarioValue, apart);
        if(!thePlayer.IsActionAllowed(EIAB_Movement) || thePlayer.isInFinisher)
        {
            W3T_FailNow("the leader's finisher took hold of this player");
        }
        return W3T_PlayStuck(bot);
    }
    if(bot.ElapsedS() - bot.scenarioFrom.Z < 3)
    {
        return false;
    }
    if(bot.scenarioFrom.Z - bot.scenarioFrom.Y < 2 || bot.scenarioValue > 3.5)
    {
        W3T_FailNow("lasted " + FloatToStringPrec(bot.scenarioFrom.Z - bot.scenarioFrom.Y, 1) + " s, up to "
            + FloatToStringPrec(bot.scenarioValue, 1) + " m apart");
        return false;
    }
    if(up > 1.0)
    {
        W3T_FailNow("a body on its feet: " + coop.BodyStateOf(npc));
        return false;
    }
    return true;
}

function W3T_PlayStuck(bot : W3T_Bot) : bool
{
    if(bot.ElapsedS() - bot.scenarioFrom.Y > 10)
    {
        W3T_FailNow("the finisher never ended");
    }
    return false;
}
