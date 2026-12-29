// finisher_seen, two bots (finishers.ws): the leader kills a bandit with a finisher (W3T_FINISHER, man_finisher_01_rp
// unless set) and the member has to see both halves of it, then a body on the ground.
// W3T_FINISHERS=off, the reverse control: the copy dies at once and the member fails, having seen no finisher.
// scenarioPhase: leader 1 bandit ready, 2 struck, 3 dead; member 1 in the party, 2 playing, 3 over.

function W3T_FinisherLeader(bot : W3T_Bot, coop : r_CoopEnemies, member : r_RemotePlayer) : bool
{
    var npc : CNewNPC;
    var finishers : r_CoopFinishers;
    var geralt : CR4Player;
    var item : SItemUniqueId;

    geralt = thePlayer;
    finishers = coop.GetFinishers();
    finishers.on = W3T_GetEnv("W3T_FINISHERS") != "off";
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
        if(!thePlayer.IsWeaponHeld('steelsword') && bot.ElapsedS() - bot.scenarioFrom.X < 20)
        {
            if(bot.ElapsedS() - bot.scenarioFrom.Z > 2)    // bare hands know no finisher
            {
                bot.scenarioFrom.Z = bot.ElapsedS();
                thePlayer.OnEquipMeleeWeapon(PW_Steel, true);
            }
            return false;
        }
        geralt.forceFinisher = true;
        geralt.forceFinisherAnimName = 'man_finisher_01_rp';
        if(W3T_GetEnv("W3T_FINISHER") != "")
        {
            geralt.forceFinisherAnimName = WO_ToName(W3T_GetEnv("W3T_FINISHER"));
        }
        npc.SetAttitude(thePlayer, AIA_Hostile);
        npc.SetHealthPerc(0.01);
        npc.SetImmortalityMode(AIM_None, AIC_Default);    // one that would only be knocked out gets a head butt
        npc.SetImmortalityMode(AIM_None, AIC_Combat);
        npc.SetImmortalityMode(AIM_None, AIC_Scene);
        npc.SetImmortalityMode(AIM_None, AIC_Fistfight);
        bot.scenarioPhase = 1;
        W3T_Log("FIN leader strikes, finisher " + NameToString(geralt.forceFinisherAnimName));
    }
    if(npc.IsAlive())
    {
        if(bot.ElapsedS() - bot.scenarioFrom.X > 60)
        {
            W3T_FailNow("the bandit would not die");
            return false;
        }
        W3T_SwingAt(bot, npc);
        item = thePlayer.GetInventory().GetItemFromSlot('l_weapon');
        W3T_Log("FIN leader weapon=" + thePlayer.GetCurrentMeleeWeaponType() + " steel=" + thePlayer.IsWeaponHeld('steelsword')
            + " silver=" + thePlayer.IsWeaponHeld('silversword') + " left=" + thePlayer.GetInventory().IsIdValid(item)
            + " second=" + thePlayer.IsSecondaryWeaponHeld() + " human=" + npc.IsHuman() + " woman=" + npc.IsWoman()
            + " barred=" + npc.HasAbility('DisableFinishers') + " air=" + thePlayer.IsInAir() + " down=" + npc.HasBuff(EET_Knockdown)
            + " unconscious=" + npc.WillBeUnconscious() + " sign=" + thePlayer.IsCurrentSignChanneled()
            + " auto=" + theGame.GetInGameConfigWrapper().GetVarValue('Gameplay', 'AutomaticFinishersEnabled')
            + " hp=" + FloatToStringPrec(npc.GetHealthPercents(), 3));
        return false;
    }
    if(bot.scenarioPhase == 1)
    {
        bot.scenarioPhase = 2;
        bot.scenarioFrom.Y = bot.ElapsedS();
        W3T_Log("FIN leader the bandit is dead; for a finisher " + (thePlayer.GetFinisherVictim() == npc)
            + ", automatic " + npc.HasAbility('ForceFinisher'));
    }
    W3T_Log("FIN leader t=" + FloatToStringPrec(bot.ElapsedS() - bot.scenarioFrom.Y, 2) + " finishing=" + thePlayer.isInFinisher
        + " begun=" + finishers.started + " told=" + finishers.told + " held=" + finishers.held + " skipped=" + finishers.lastRefused
        + " apart=" + FloatToStringPrec(VecDistance(thePlayer.GetWorldPosition(), npc.GetWorldPosition()), 2) + " "
        + coop.BodyStateOf(npc) + " pelvis=" + FloatToStringPrec(W3T_BoneUp(npc, 'pelvis'), 2) + " wounded=" + W3T_Wounded(npc));
    if(bot.ElapsedS() - bot.scenarioFrom.Y < 9)
    {
        return false;
    }
    geralt.forceFinisher = false;
    if(finishers.on && finishers.started != 1)
    {
        W3T_FailNow("finishers begun: " + finishers.started);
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
    var hips : Vector;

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
    W3T_LookAt(npc.GetWorldPosition());
    up = StringToFloat(StrBeforeFirst(StrAfterFirst(coop.BodyStateOf(npc), "up="), " "), -9);
    apart = VecDistance(leader.ghost.GetWorldPosition(), npc.GetWorldPosition());
    hips = CoopBoneSpot(npc, 'pelvis');
    W3T_Log("FIN member t=" + FloatToStringPrec(bot.ElapsedS() - bot.scenarioFrom.Y, 2) + " played=" + finishers.played
        + " apart=" + FloatToStringPrec(apart, 2) + " " + coop.BodyStateOf(npc) + " pelvis=" + FloatToStringPrec(W3T_BoneUp(npc, 'pelvis'), 2) + " wounded=" + W3T_Wounded(npc)
        + " hips=" + FloatToStringPrec(hips.Z, 2) + " free=" + thePlayer.IsActionAllowed(EIAB_Movement));
    if(finishers.played == 0)
    {
        W3T_FailNow("the copy died with no finisher: " + finishers.lastRefused);
        return false;
    }
    if(npc.IsAlive())
    {
        bot.scenarioFrom.Z = bot.ElapsedS();
        bot.scenarioFrom.X = hips.Z;
        bot.scenarioValue = MaxF(bot.scenarioValue, apart);
        if(!thePlayer.IsActionAllowed(EIAB_Movement) || thePlayer.isInFinisher)
        {
            W3T_FailNow("the leader's finisher took hold of this player");
        }
        return W3T_PlayStuck(bot);
    }
    if(hips.Z > bot.scenarioFrom.X + 0.5)
    {
        W3T_FailNow("the body flew up " + FloatToStringPrec(hips.Z - bot.scenarioFrom.X, 2) + " m");
        return false;
    }
    if(bot.ElapsedS() - bot.scenarioFrom.Z < 3)
    {
        return false;
    }
    if(bot.scenarioFrom.Z - bot.scenarioFrom.Y < 1.4 || bot.scenarioValue > 3.5)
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

// how high a bone is over where the body stands
function W3T_BoneUp(npc : CNewNPC, bone : name) : float
{
    var spot, feet : Vector;

    spot = CoopBoneSpot(npc, bone);
    feet = npc.GetWorldPosition();
    return spot.Z - feet.Z;
}
