// finisher_seen, two bots (finishers.ws): the leader kills a bandit with a finisher (W3T_FINISHER, man_finisher_01_rp
// unless set) and the member has to see both halves of it, then a body on the ground.
// W3T_FINISHERS=off, the reverse control: the copy dies at once and the member fails, having seen no finisher.
// W3T_FINISH_BY=member: the member kills it instead (W3T_MemberFinishes, W3T_LeaderSees), and the leader has to see that.
// W3T_FINISHER=any then forces nothing: the game's own odds and choice, from a spot level with the bandit.
// W3T_FINISHERS=deaf then has the member ignore the leader's answer: no finisher, and the bandit still dies for both.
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

// W3T_FINISH_BY=member, the leader: it readies the bandit and watches. The member's finisher has to play on the real one,
// next to the member's character, which dies when that is over and lies on the ground.
function W3T_LeaderSees(bot : W3T_Bot, coop : r_CoopEnemies, member : r_RemotePlayer) : bool
{
    var npc : CNewNPC;
    var finishers : r_CoopFinishers;
    var mode : string;
    var lasted, up : float;

    finishers = coop.GetFinishers();
    mode = W3T_GetEnv("W3T_FINISHERS");
    finishers.on = mode != "off";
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
            return false;
        }
        npc.SetHealthPerc(0.01);
        npc.SetImmortalityMode(AIM_None, AIC_Default);
        npc.SetImmortalityMode(AIM_None, AIC_Combat);
        npc.SetImmortalityMode(AIM_None, AIC_Scene);
        npc.SetImmortalityMode(AIM_None, AIC_Fistfight);
        bot.scenarioPhase = 1;
        W3T_Log("FINM leader the bandit is ready");
        return false;
    }
    W3T_LookAt(npc.GetWorldPosition());
    up = StringToFloat(StrBeforeFirst(StrAfterFirst(coop.BodyStateOf(npc), "up="), " "), -9);
    if(npc.IsAlive())
    {
        if(bot.ElapsedS() - bot.scenarioFrom.X > 60)
        {
            W3T_FailNow("the bandit would not die; agreed " + finishers.granted + " times");
            return false;
        }
        if(finishers.granted == 0)
        {
            return false;
        }
        if(bot.scenarioPhase == 1)
        {
            bot.scenarioPhase = 2;
            bot.scenarioFrom.Y = bot.ElapsedS();
            bot.scenarioFrom.Z = 0;
            bot.scenarioValue = 0;
        }
        if(finishers.played > 0)
        {
            if(bot.scenarioFrom.Z == 0)
            {
                bot.scenarioFrom.Z = bot.ElapsedS();
            }
            if(member.ghost && bot.ElapsedS() - bot.scenarioFrom.Z > 0.5)
            {
                bot.scenarioValue = MaxF(bot.scenarioValue, VecDistance(member.ghost.GetWorldPosition(), npc.GetWorldPosition()));
            }
        }
    }
    else if(bot.scenarioPhase < 3)
    {
        if(bot.scenarioPhase < 2)
        {
            W3T_Log("FINM leader the bandit died with nothing agreed");
            bot.scenarioFrom.Y = bot.ElapsedS();
        }
        bot.scenarioPhase = 3;
        bot.scenarioTime = bot.ElapsedS();
    }
    W3T_Log("FINM leader t=" + FloatToStringPrec(bot.ElapsedS() - bot.scenarioFrom.Y, 2) + " alive=" + npc.IsAlive()
        + " agreed=" + finishers.granted + " seen=" + finishers.played + " expired=" + finishers.expired
        + " skipped=" + finishers.lastRefused + " apart=" + FloatToStringPrec(VecDistance(member.ghost.GetWorldPosition(), npc.GetWorldPosition()), 2)
        + " " + coop.BodyStateOf(npc) + " body=" + W3T_VecStr(CoopBoneSpot(npc, 'pelvis')) + " pelvis=" + FloatToStringPrec(W3T_BoneUp(npc, 'pelvis'), 2) + " wounded=" + W3T_Wounded(npc)
        + " free=" + thePlayer.IsActionAllowed(EIAB_Movement));
    if(thePlayer.isInFinisher || !thePlayer.IsActionAllowed(EIAB_Movement))
    {
        W3T_FailNow("the member's finisher took hold of this player");
        return false;
    }
    if(bot.scenarioPhase < 3)
    {
        return false;
    }
    if(bot.ElapsedS() - bot.scenarioTime < 3)
    {
        return false;
    }
    if(up > 1.0)
    {
        W3T_FailNow("a body on its feet: " + coop.BodyStateOf(npc));
        return false;
    }
    if(mode == "deaf")
    {
        if(finishers.expired != 1 || bot.scenarioTime - bot.scenarioFrom.Y > 2)
        {
            W3T_FailNow("no finisher came, and it died after " + FloatToStringPrec(bot.scenarioTime - bot.scenarioFrom.Y, 1) + " s, given up " + finishers.expired);
            return false;
        }
        return true;
    }
    if(finishers.played == 0)
    {
        W3T_FailNow("the bandit died with no finisher: " + finishers.lastRefused);
        return false;
    }
    lasted = bot.scenarioTime - bot.scenarioFrom.Z;
    if(lasted < 1.4 || bot.scenarioValue > 3.5)
    {
        W3T_FailNow("lasted " + FloatToStringPrec(lasted, 1) + " s, up to " + FloatToStringPrec(bot.scenarioValue, 1) + " m apart");
        return false;
    }
    return true;
}

// ...and the member, who strikes: its Geralt has to be in the game's own finisher, get free of it, and leave one body.
function W3T_MemberFinishes(bot : W3T_Bot, client : r_MultiplayerClient, coop : r_CoopEnemies, leader : r_RemotePlayer) : bool
{
    var npc : CNewNPC;
    var finishers : r_CoopFinishers;
    var geralt : CR4Player;
    var mode : string;
    var up : float;
    var i : int;

    geralt = thePlayer;
    finishers = coop.GetFinishers();
    mode = W3T_GetEnv("W3T_FINISHERS");
    finishers.on = mode != "off";
    finishers.deaf = mode == "deaf";
    if(W3T_GetEnv("W3T_FINISHER") == "any" && bot.scenarioFrom.Y == 0)
    {
        bot.scenarioFrom.Y = bot.ElapsedS();
        W3T_ToOpenGround();
    }
    if(!client.getInParty())
    {
        if(bot.scenarioFrom.Y > 0 && bot.ElapsedS() - bot.scenarioFrom.Y < 3)
        {
            return false;   // the leader sees it arrive first: the bandit appears next to it
        }
        W3T_Log("PARTY join " + leader.username);
        thePlayer.SetImmortalityMode(AIM_Invulnerable, AIC_Cheat, true);
        client.joinParty(leader.username);
        return false;
    }
    if(!bot.scenarioEntity)
    {
        for(i = 0; i < coop.PuppetCount(); i += 1)
        {
            if(coop.PuppetAt(i).IsHuman())
            {
                bot.scenarioEntity = coop.PuppetAt(i);
                bot.scenarioFrom.X = bot.ElapsedS();
            }
        }
        return false;
    }
    npc = (CNewNPC)bot.scenarioEntity;
    if(bot.scenarioPhase == 0)
    {
        geralt.forceFinisher = W3T_GetEnv("W3T_FINISHER") != "any";
        geralt.forceFinisherAnimName = 'man_finisher_01_rp';
        if(W3T_GetEnv("W3T_FINISHER") != "" && geralt.forceFinisher)
        {
            geralt.forceFinisherAnimName = WO_ToName(W3T_GetEnv("W3T_FINISHER"));
        }
        if(!thePlayer.IsWeaponHeld('steelsword'))
        {
            if(bot.ElapsedS() - bot.scenarioFrom.Z > 2)
            {
                bot.scenarioFrom.Z = bot.ElapsedS();
                thePlayer.OnEquipMeleeWeapon(PW_Steel, true);
            }
            return false;
        }
        if(bot.ElapsedS() - bot.scenarioFrom.X < 9)
        {
            return false;   // the leader makes it weak first
        }
        bot.scenarioPhase = 1;
    }
    if(bot.scenarioPhase == 1 && npc.IsAlive())
    {
        if(bot.ElapsedS() - bot.scenarioFrom.X > 60)
        {
            W3T_FailNow("the copy would not die");
            return false;
        }
        if(W3T_GetEnv("W3T_FINISHER") == "any" && W3T_Above(npc) > 0.3)
        {
            W3T_StepLevel(npc);
            return false;
        }
        W3T_SwingAt(bot, npc);
        W3T_Log("FINM member strikes, may=" + WO_MayFinish(npc) + " can=" + WO_CanStrike(npc) + W3T_WhyNot(npc) + " asked=" + finishers.asked + " skipped=" + finishers.lastRefused);
        return false;
    }
    if(bot.scenarioPhase == 1)
    {
        bot.scenarioPhase = 2;
        bot.scenarioFrom.Y = bot.ElapsedS();
        bot.scenarioValue = 0;
    }
    if(thePlayer.isInFinisher)
    {
        bot.scenarioValue += 1;
    }
    up = StringToFloat(StrBeforeFirst(StrAfterFirst(coop.BodyStateOf(npc), "up="), " "), -9);
    W3T_Log("FINM member t=" + FloatToStringPrec(bot.ElapsedS() - bot.scenarioFrom.Y, 2) + " finishing=" + thePlayer.isInFinisher
        + " begun=" + finishers.started + " told=" + finishers.told + " skipped=" + finishers.lastRefused
        + " apart=" + FloatToStringPrec(VecDistance(thePlayer.GetWorldPosition(), npc.GetWorldPosition()), 2) + " " + coop.BodyStateOf(npc)
        + " body=" + W3T_VecStr(CoopBoneSpot(npc, 'pelvis')) + " pelvis=" + FloatToStringPrec(W3T_BoneUp(npc, 'pelvis'), 2) + " wounded=" + W3T_Wounded(npc)
        + " free=" + thePlayer.IsActionAllowed(EIAB_Movement) + " attack=" + thePlayer.IsActionAllowed(EIAB_LightAttacks));
    if(bot.ElapsedS() - bot.scenarioFrom.Y < 9)
    {
        return false;
    }
    geralt.forceFinisher = false;
    if(up > 1.0)
    {
        W3T_FailNow("a body on its feet: " + coop.BodyStateOf(npc));
        return false;
    }
    if(thePlayer.isInFinisher || !thePlayer.IsActionAllowed(EIAB_Movement) || !thePlayer.IsActionAllowed(EIAB_LightAttacks)
        || !thePlayer.IsActionAllowed(EIAB_Interactions))
    {
        W3T_FailNow("this player is still held");
        return false;
    }
    if(mode == "deaf")
    {
        return finishers.started == 0;
    }
    if(finishers.started != 1 || bot.scenarioValue < 5)
    {
        W3T_FailNow("finishers begun: " + finishers.started + ", seen under way " + bot.scenarioValue + " times: " + finishers.lastRefused);
        return false;
    }
    return true;
}

// what WO_MayFinish looks at
function W3T_WhyNot(npc : CNewNPC) : string
{
    var gap : Vector;
    var targets : array<CActor>;

    targets = thePlayer.GetMoveTargets();
    gap = npc.GetWorldPosition() - thePlayer.GetWorldPosition();
    return " (auto=" + theGame.GetInGameConfigWrapper().GetVarValue('Gameplay', 'AutomaticFinishersEnabled')
        + " forced=" + thePlayer.forceFinisher + " air=" + thePlayer.IsInAir() + " sign=" + thePlayer.IsCurrentSignChanneled()
        + " second=" + thePlayer.IsSecondaryWeaponHeld() + " scene=" + theGame.IsDialogOrCutscenePlaying()
        + " left=" + thePlayer.inv.IsIdValid(thePlayer.inv.GetItemFromSlot('l_weapon')) + " dz=" + FloatToStringPrec(gap.Z, 2)
        + " d=" + FloatToStringPrec(VecLength2D(gap), 2) + " man=" + npc.IsHuman() + " woman=" + npc.IsWoman()
        + " targets=" + targets.Size() + " room=" + theGame.GetWorld().NavigationCircleTest(npc.GetWorldPosition(), 2.0)
        + " faint=" + npc.WillBeUnconscious() + "/" + npc.IsKnockedUnconscious() + ")";
}

// this player to a spot 1.8 m from the bandit and level with it: the game makes no finisher across 0.4 m of height
function W3T_StepLevel(npc : CNewNPC)
{
    var at, spot, best : Vector;
    var rot : EulerAngles;
    var z, off : float;
    var i : int;

    at = npc.GetWorldPosition();
    off = 0.25;
    for(i = 0; i < 24; i += 1)
    {
        spot = at + VecFromHeading(i * 15.0) * 1.8;
        if(theGame.GetWorld().NavigationComputeZ(spot, at.Z - 1.0, at.Z + 1.0, z))
        {
            if(AbsF(z - at.Z) < off)
            {
                off = AbsF(z - at.Z);
                best = spot;
                best.Z = z;
            }
        }
    }
    W3T_Log("FINM level spot off by " + FloatToStringPrec(off, 2));
    if(off < 0.25)
    {
        rot.Yaw = VecHeading(at - best);
        thePlayer.TeleportWithRotation(best, rot);
    }
}

function W3T_Above(npc : CNewNPC) : float
{
    var gap : Vector;

    gap = npc.GetWorldPosition() - thePlayer.GetWorldPosition();
    return AbsF(gap.Z);
}

// this player to the nearest open ground within 60 m: the game wants 2 m free around a finisher's victim
function W3T_ToOpenGround()
{
    var world : CWorld;
    var at, spot, best : Vector;
    var z, far, room : float;
    var i, found : int;

    world = theGame.GetWorld();
    at = thePlayer.GetWorldPosition();
    room = 2.0;
    for(far = 0; far <= 60 && room < 3.0; far += 4)
    {
        for(i = 0; i < 16; i += 1)
        {
            spot = at + VecFromHeading(i * 22.5) * far;
            if(world.NavigationComputeZ(spot, at.Z - 15.0, at.Z + 15.0, z))
            {
                found += 1;
                spot.Z = z;
                while(room < 5.0 && world.NavigationCircleTest(spot, room + 0.5))
                {
                    room += 0.5;
                    best = spot;
                }
            }
        }
    }
    W3T_Log("FINM open ground: " + FloatToStringPrec(room, 1) + " m free, " + FloatToStringPrec(VecDistance(at, best), 0) + " m away, of "
        + found + " spots");
    if(room > 2.0)
    {
        thePlayer.Teleport(best);
    }
}
