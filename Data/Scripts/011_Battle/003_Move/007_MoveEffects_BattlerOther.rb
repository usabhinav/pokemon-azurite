#===============================================================================
# Puts the target to sleep.
#===============================================================================
class Battle::Move::SleepTarget < Battle::Move
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    return false if damagingMove?
    return !target.pbCanSleep?(user, show_message, self)
  end

  def pbEffectAgainstTarget(user, target)
    return if damagingMove?
    target.pbSleep
  end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    target.pbSleep if target.pbCanSleep?(user, false, self)
  end
end

#===============================================================================
# Puts the target to sleep. Fails if user is not Darkrai. (Dark Void (Gen 7+))
#===============================================================================
class Battle::Move::SleepTargetIfUserDarkrai < Battle::Move::SleepTarget
  def pbMoveFailed?(user, targets)
    if !user.isSpecies?(:DARKRAI) && user.effects[PBEffects::TransformSpecies] != :DARKRAI
      @battle.pbDisplay(_INTL("But {1} can't use the move!", user.pbThis(true)))
      return true
    end
    return false
  end
end

#===============================================================================
# Puts the target to sleep. Changes the user's form if the user is Meloetta.
# (Relic Song)
#===============================================================================
class Battle::Move::SleepTargetChangeUserMeloettaForm < Battle::Move::SleepTarget
  def pbEndOfMoveUsageEffect(user, targets, numHits, switchedBattlers)
    return if numHits == 0
    return if user.fainted? || user.effects[PBEffects::Transform]
    return if !user.isSpecies?(:MELOETTA)
    return if user.hasActiveAbility?([:SHEERFORCE, :MORALPACT]) && @addlEffect > 0
    return if user.form >= 2 # Crystallized
    newForm = (user.form + 1) % 2
    user.pbChangeForm(newForm, _INTL("{1} transformed!", user.pbThis))
  end
end

#===============================================================================
# Makes the target drowsy; it falls asleep at the end of the next turn. (Yawn)
#===============================================================================
class Battle::Move::SleepTargetNextTurn < Battle::Move
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    if target.effects[PBEffects::Yawn] > 0
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return true if !target.pbCanSleep?(user, true, self)
    return false
  end

  def pbEffectAgainstTarget(user, target)
    target.effects[PBEffects::Yawn] = 2
    @battle.pbDisplay(_INTL("{1} made {2} drowsy!", user.pbThis, target.pbThis(true)))
  end
end

#===============================================================================
# Puts the target and the user to sleep. (Dream Dance)
#===============================================================================
class Battle::Move::SleepTargetAndUser < Battle::Move::SleepTarget
  def pbEffectGeneral(user)
    if user.pbCanSleep?(user, true, self)
      user.pbSleepSelf
    end
  end
end

#===============================================================================
# Poisons the target.
#===============================================================================
class Battle::Move::PoisonTarget < Battle::Move
  def canMagicCoat?; return true; end

  def initialize(battle, move)
    super
    @toxic = false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    return false if damagingMove?
    return !target.pbCanPoison?(user, show_message, self)
  end

  def pbEffectAgainstTarget(user, target)
    return if damagingMove?
    target.pbPoison(user, nil, @toxic)
  end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    target.pbPoison(user, nil, @toxic) if target.pbCanPoison?(user, false, self)
  end
end

#===============================================================================
# Poisons the target. Removes trapping moves, entry hazards and Leech Seed on
# user/user's side. (Mortal Spin)
#===============================================================================
class Battle::Move::PoisonTargetRemoveUserBindingAndEntryHazards < Battle::Move::PoisonTarget
  def pbEffectAfterAllHits(user, target)
    return if user.fainted? || target.damageState.unaffected
    if user.effects[PBEffects::Trapping] > 0
      trapMove = GameData::Move.get(user.effects[PBEffects::TrappingMove]).name
      trapUser = @battle.battlers[user.effects[PBEffects::TrappingUser]]
      @battle.pbDisplay(_INTL("{1} got free of {2} {3}!", user.pbThis, trapUser.pbOfThis(true), trapMove))
      user.effects[PBEffects::Trapping]     = 0
      user.effects[PBEffects::TrappingMove] = nil
      user.effects[PBEffects::TrappingUser] = -1
    end
    if user.effects[PBEffects::LeechSeed] >= 0
      user.effects[PBEffects::LeechSeed] = -1
      @battle.pbDisplay(_INTL("{1} shed Leech Seed!", user.pbThis))
    end
    if user.pbOwnSide.effects[PBEffects::StealthRock]
      user.pbOwnSide.effects[PBEffects::StealthRock] = false
      @battle.pbDisplay(_INTL("{1} blew away stealth rocks!", user.pbThis))
    end
    if user.pbOwnSide.effects[PBEffects::Spikes] > 0
      user.pbOwnSide.effects[PBEffects::Spikes] = 0
      @battle.pbDisplay(_INTL("{1} blew away spikes!", user.pbThis))
    end
    if user.pbOwnSide.effects[PBEffects::ToxicSpikes] > 0
      user.pbOwnSide.effects[PBEffects::ToxicSpikes] = 0
      @battle.pbDisplay(_INTL("{1} blew away poison spikes!", user.pbThis))
    end
    if user.pbOwnSide.effects[PBEffects::StickyWeb]
      user.pbOwnSide.effects[PBEffects::StickyWeb] = false
      @battle.pbDisplay(_INTL("{1} blew away sticky webs!", user.pbThis))
    end
    if user.pbOwnSide.effects[PBEffects::VoltSpikes] > 0
      user.pbOwnSide.effects[PBEffects::VoltSpikes] = 0
      @battle.pbDisplay(_INTL("{1} blew away volt spikes!", user.pbThis))
      @battle.eachSameSideBattler(target.index) do |t|
        if t.pbCanParalyze?(user, false, self)
          t.pbParalyze(user)
        end
      end
    end
    if user.pbOwnSide.effects[PBEffects::ChargedSpikes]
      user.pbOwnSide.effects[PBEffects::ChargedSpikes] = false
      @battle.pbDisplay(_INTL("{1} blew away charged spikes!", user.pbThis))
    end
    if user.pbOwnSide.effects[PBEffects::BubbleTrap] > 0
      user.pbOwnSide.effects[PBEffects::BubbleTrap] = 0
      @battle.pbDisplay(_INTL("{1} blew away the bubble trap!", user.pbThis))
    end
    if user.pbOwnSide.effects[PBEffects::StickyWeb]
      user.pbOwnSide.effects[PBEffects::StickyWeb] = false
      @battle.pbDisplay(_INTL("{1} blew away sticky webs!", user.pbThis))
    end
    if user.pbOwnSide.effects[PBEffects::AsteroidBelt] > 0
      user.pbOwnSide.effects[PBEffects::AsteroidBelt] = 0
      @battle.pbDisplay(_INTL("{1} blew away asteroids!", user.pbThis))
    end
  end
end

#===============================================================================
# Poisons the target and decreases its Speed by 1 stage. (Toxic Thread)
#===============================================================================
class Battle::Move::PoisonTargetLowerTargetSpeed1 < Battle::Move
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    if !target.pbCanPoison?(user, false, self) &&
       !target.pbCanLowerStatStage?(:SPEED, user, self)
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    target.pbPoison(user) if target.pbCanPoison?(user, false, self)
    if target.pbCanLowerStatStage?(:SPEED, user, self)
      target.pbLowerStatStage(:SPEED, 1, user)
    end
  end
end

#===============================================================================
# Badly poisons the target. (Poison Fang, Toxic)
#===============================================================================
class Battle::Move::BadPoisonTarget < Battle::Move::PoisonTarget
  def initialize(battle, move)
    super
    @toxic = true
  end

  def pbOverrideSuccessCheckPerHit(user, target)
    return (Settings::MORE_TYPE_EFFECTS && statusMove? && user.pbHasType?(:POISON))
  end
end

#===============================================================================
# Poisons or sleeps or paralyzes the target. (Powder Storm, Pixie Dust)
#===============================================================================
class Battle::Move::PoisonTargetOrSleepTargetOrParalyzeTarget < Battle::Move
  def canMagicCoat?; return true; end

  def initialize(battle, move)
    super
    @toxic = false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    return false if damagingMove?
    if !target.pbCanParalyze?(user, false, self) &&
       !target.pbCanPoison?(user, false, self) &&
       !target.pbCanSleep?(user, false, self)
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    return if damagingMove?
    inflictRandomStatusOnTarget(user, target, [:PARALYZE, :POISON, :SLEEP])
  end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    inflictRandomStatusOnTarget(user, target, [:PARALYZE, :POISON, :SLEEP])
  end
end

#===============================================================================
# Poisons the target. If target is already poisoned, makes the poison toxic, and
# if the target is already badly poisoned, makes the toxic worse. Also, if
# target is already poisoned, power increases by 1.5x. (Inject)
#===============================================================================
class Battle::Move::PoisonTargetBoostToxicityOnConsecutiveUseAndPowerIncreasesIfTargetPoisoned < Battle::Move
  def canMagicCoat?; return true; end

  def pbBaseDamage(baseDmg, user, target)
    baseDmg = (baseDmg * 1.5).round if target.status == :POISON
    return baseDmg
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    return false if damagingMove?
    return target.status != :POISON && !target.pbCanPoison?(user, show_message, self)
  end

  def poisonEffect(user, target)
    can_poison = target.pbCanPoison?(user, false, self)
    return if target.status != :POISON && !can_poison
    if can_poison
      target.pbPoison(user, nil, false)
    elsif target.statusCount == 0
      target.statusCount = 1
      @battle.pbDisplay(_INTL("{1} was badly poisoned!", target.pbThis))
    elsif target.effects[PBEffects::Toxic] < 16
      target.effects[PBEffects::Toxic] += 1
      @battle.pbDisplay(_INTL("{1}'s toxic poison became worse!", target.pbThis))
    elsif !damagingMove?
      @battle.pbDisplay(_INTL("{1}'s toxic poison is already at its worst!", target.pbThis))
    end
  end

  def pbEffectAgainstTarget(user, target)
    return if damagingMove?
    poisonEffect(user, target)
  end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    poisonEffect(user, target)
  end
end

#===============================================================================
# Paralyzes the target.
#===============================================================================
class Battle::Move::ParalyzeTarget < Battle::Move
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    return false if damagingMove?
    return !target.pbCanParalyze?(user, show_message, self)
  end

  def pbEffectAgainstTarget(user, target)
    return if damagingMove?
    target.pbParalyze(user)
  end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    target.pbParalyze(user) if target.pbCanParalyze?(user, false, self)
  end
end

#===============================================================================
# Paralyzes the target. Doesn't affect target if move's type has no effect on
# it. (Thunder Wave)
#===============================================================================
class Battle::Move::ParalyzeTargetIfNotTypeImmune < Battle::Move::ParalyzeTarget
  def pbFailsAgainstTarget?(user, target, show_message)
    if Effectiveness.ineffective?(target.damageState.typeMod)
      @battle.pbDisplay(_INTL("It doesn't affect {1}...", target.pbThis(true))) if show_message
      return true
    end
    return super
  end
end

#===============================================================================
# Paralyzes the target. Accuracy perfect in rain, 50% in sunshine. Hits some
# semi-invulnerable targets. (Thunder)
#===============================================================================
class Battle::Move::ParalyzeTargetAlwaysHitsInRainHitsTargetInSky < Battle::Move::ParalyzeTarget
  def hitsFlyingTargets?; return true; end

  def pbBaseAccuracy(user, target)
    return 50 if user.hasActiveAbility?(:MEGASOL)
    case target.effectiveWeather
    when :Sun, :HarshSun
      return 50
    when :Rain, :HeavyRain, :Thunderstorm
      return 0
    end
    return super
  end
end

#===============================================================================
# Paralyzes the target. May cause the target to flinch. (Thunder Fang)
#===============================================================================
class Battle::Move::ParalyzeFlinchTarget < Battle::Move
  def flinchingMove?; return true; end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    chance = pbAdditionalEffectChance(user, target, 10)
    return if chance == 0
    if target.pbCanParalyze?(user, false, self) && @battle.pbRandom(100) < chance
      target.pbParalyze(user)
    end
    target.pbFlinch(user) if @battle.pbRandom(100) < chance
  end
end

#===============================================================================
# Paralyzes and either infatuates or confuses the target, depending on the
# species (always infatuate for Kurian Plusle, always confuse for Kurian Minun,
# otherwise it randomly picks one of the two). (Volt Attract)
#===============================================================================
class Battle::Move::ParalyzeTargetAndAttractOrConfuseTargetDependingOnSpecies < Battle::Move
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    if user.isSpecies?(:PLUSLE) && user.form == 1
      ret = !target.pbCanParalyze?(user, false, self) &&
            !target.pbCanAttract?(user, false)
    elsif user.isSpecies?(:MINUN) && user.form == 1
      ret = !target.pbCanParalyze?(user, false, self) &&
            !target.pbCanConfuse?(user, false, self)
    else
      ret = !target.pbCanParalyze?(user, false, self) &&
            !target.pbCanConfuse?(user, false, self) &&
            !target.pbCanAttract?(user, false)
    end
    if ret
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
    end
    return ret
  end

  def pbEffectAgainstTarget(user, target)
    if target.pbCanParalyze?(user, false, self)
      target.pbParalyze(user)
    end
    should_attempt_infatuate_instead_of_confuse = nil
    can_attract = target.pbCanAttract?(user, false)
    can_confuse = target.pbCanConfuse?(user, false, self)
    if user.isSpecies?(:PLUSLE) && user.form == 1
      # Infatuate
      should_attempt_infatuate_instead_of_confuse = true
    elsif user.isSpecies?(:MINUN) && user.form == 1
      # Confuse
      should_attempt_infatuate_instead_of_confuse = false
    elsif !can_attract
      # Confuse because infatuation is not possible
      should_attempt_infatuate_instead_of_confuse = false
    elsif !can_confuse
      # Infatuate because confusion is not possible
      should_attempt_infatuate_instead_of_confuse = true
    else
      # Either infatuate or confuse
      should_attempt_infatuate_instead_of_confuse = (@battle.pbRandom(2) == 0)
    end
    if should_attempt_infatuate_instead_of_confuse
      target.pbAttract(user) if can_attract
    else
      target.pbConfuse if can_confuse
    end
  end
end

#===============================================================================
# Burns the target.
#===============================================================================
class Battle::Move::BurnTarget < Battle::Move
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    return false if damagingMove?
    return !target.pbCanBurn?(user, show_message, self)
  end

  def pbEffectAgainstTarget(user, target)
    return if damagingMove?
    target.pbBurn(user)
  end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    target.pbBurn(user) if target.pbCanBurn?(user, false, self)
  end
end

#===============================================================================
# Burns the target if any of its stats were increased this round.
# (Burning Jealousy)
#===============================================================================
class Battle::Move::BurnTargetIfTargetStatsRaisedThisTurn < Battle::Move::BurnTarget
  def pbAdditionalEffect(user, target)
    super if target.statsRaisedThisRound
  end
end

#===============================================================================
# Burns the target. May cause the target to flinch. (Fire Fang)
#===============================================================================
class Battle::Move::BurnFlinchTarget < Battle::Move
  def flinchingMove?; return true; end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    chance = pbAdditionalEffectChance(user, target, 10)
    return if chance == 0
    if target.pbCanBurn?(user, false, self) && @battle.pbRandom(100) < chance
      target.pbBurn(user)
    end
    target.pbFlinch(user) if @battle.pbRandom(100) < chance
  end
end

#===============================================================================
# Burns the target at the end of the next round unless they swap out.
# (Fireworks)
#===============================================================================
class Battle::Move::BurnTargetAtEndOfNextTurn < Battle::Move
  def pbFailsAgainstTarget?(user, target, show_message)
    if target.effects[PBEffects::Fireworks] > 0
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    target.effects[PBEffects::Fireworks] = 2
    @battle.pbDisplay(_INTL("{1} launched fireworks towards {2}!", user.pbThis, target.pbThis(true)))
  end
end

#===============================================================================
# Freezes the target.
#===============================================================================
class Battle::Move::FreezeTarget < Battle::Move
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    return false if damagingMove?
    return !target.pbCanFreeze?(user, show_message, self)
  end

  def pbEffectAgainstTarget(user, target)
    return if damagingMove?
    target.pbFreeze
  end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    target.pbFreeze if target.pbCanFreeze?(user, false, self)
  end
end

#===============================================================================
# Freezes the target. Effectiveness against Water-type is 2x. (Freeze-Dry)
#===============================================================================
class Battle::Move::FreezeTargetSuperEffectiveAgainstWater < Battle::Move::FreezeTarget
  def pbCalcTypeModSingle(moveType, defType, user, target)
    return Effectiveness::SUPER_EFFECTIVE_ONE if defType == :WATER
    return super
  end
end

#===============================================================================
# Freezes the target. Accuracy perfect in hail. (Blizzard)
#===============================================================================
class Battle::Move::FreezeTargetAlwaysHitsInHail < Battle::Move::FreezeTarget
  def pbBaseAccuracy(user, target)
    return 0 if [:Hail, :Snowstorm].include?(target.effectiveWeather) && !user.hasActiveAbility?(:MEGASOL)
    return super
  end
end

#===============================================================================
# Freezes the target. May cause the target to flinch. (Ice Fang)
#===============================================================================
class Battle::Move::FreezeFlinchTarget < Battle::Move
  def flinchingMove?; return true; end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    chance = pbAdditionalEffectChance(user, target, 10)
    return if chance == 0
    if target.pbCanFreeze?(user, false, self) && @battle.pbRandom(100) < chance
      target.pbFreeze
    end
    target.pbFlinch(user) if @battle.pbRandom(100) < chance
  end
end

#===============================================================================
# Freezes the target. May cause the target to flinch. (Frost Bite)
#===============================================================================
class Battle::Move::FreezeFlinchTarget30Percent < Battle::Move
  def flinchingMove?; return true; end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    chance = pbAdditionalEffectChance(user, target, 30)
    return if chance == 0
    if target.pbCanFreeze?(user, false, self) && @battle.pbRandom(100) < chance
      target.pbFreeze
    end
    target.pbFlinch(user) if @battle.pbRandom(100) < chance
  end
end

#===============================================================================
# Burns, freezes or paralyzes the target. (Tri Attack)
#===============================================================================
class Battle::Move::ParalyzeBurnOrFreezeTarget < Battle::Move
  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    case @battle.pbRandom(3)
    when 0 then target.pbBurn(user) if target.pbCanBurn?(user, false, self)
    when 1 then target.pbFreeze if target.pbCanFreeze?(user, false, self)
    when 2 then target.pbParalyze(user) if target.pbCanParalyze?(user, false, self)
    end
  end
end

#===============================================================================
# Poisons, paralyzes or puts to sleep the target. (Dire Claw)
#===============================================================================
class Battle::Move::PoisonParalyzeOrSleepTarget < Battle::Move
  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    case @battle.pbRandom(3)
    when 0 then target.pbSleep          if target.pbCanSleep?(user, false, self)
    when 1 then target.pbPoison(user)   if target.pbCanPoison?(user, false, self)
    when 2 then target.pbParalyze(user) if target.pbCanParalyze?(user, false, self)
    end
  end
end

#===============================================================================
# Burns or freezes the target. (Warp Storm)
#===============================================================================
class Battle::Move::BurnOrFreezeTarget < Battle::Move
  def pbAdditionalEffect(user,target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    case @battle.pbRandom(2)
    when 0; target.pbBurn(user) if target.pbCanBurn?(user, false, self)
    when 1; target.pbFreeze if target.pbCanFreeze?(user, false, self)
    end
  end
end

#===============================================================================
# User passes its status problem to the target. (Psycho Shift)
#===============================================================================
class Battle::Move::GiveUserStatusToTarget < Battle::Move
  def pbMoveFailed?(user, targets)
    if user.status == :NONE
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    if !target.pbCanInflictStatus?(user.status, user, false, self)
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    msg = ""
    case user.status
    when :SLEEP
      target.pbSleep
      msg = _INTL("{1} woke up.", user.pbThis)
    when :POISON
      target.pbPoison(user, nil, user.statusCount != 0)
      msg = _INTL("{1} was cured of its poisoning.", user.pbThis)
    when :BURN
      target.pbBurn(user)
      msg = _INTL("{1}'s burn was healed.", user.pbThis)
    when :PARALYSIS
      target.pbParalyze(user)
      msg = _INTL("{1} was cured of paralysis.", user.pbThis)
    when :FROZEN
      target.pbFreeze
      msg = _INTL("{1} was thawed out.", user.pbThis)
    end
    if msg != ""
      user.pbCureStatus(false)
      @battle.pbDisplay(msg)
    end
  end
end

#===============================================================================
# User passes its status problems and stat debuffs to the target. (Curse Tag)
#===============================================================================
class Battle::Move::GiveUserStatusAndStatDebuffsToTarget < Battle::Move
  def pbEffectAgainstTarget(user, target)
    # Normal status conditions
    msg = ""
    case user.status
    when :SLEEP
      target.pbSleep if target.pbCanSleep?(user, false, self)
      msg = _INTL("{1} woke up.", user.pbThis)
    when :POISON
      target.pbPoison(user, nil, user.statusCount != 0) if target.pbCanPoison?(user, false, self)
      msg = _INTL("{1} was cured of its poisoning.", user.pbThis)
    when :BURN
      target.pbBurn(user) if target.pbCanBurn?(user, false, self)
      msg = _INTL("{1}'s burn was healed.", user.pbThis)
    when :PARALYSIS
      target.pbParalyze(user) if target.pbCanParalyze?(user, false, self)
      msg = _INTL("{1} was cured of paralysis.", user.pbThis)
    when :FROZEN
      target.pbFreeze if target.pbCanFreeze?(user, false, self)
      msg = _INTL("{1} was thawed out.", user.pbThis)
    end
    if msg != ""
      user.pbCureStatus(false)
      @battle.pbDisplay(msg)
    end
    # Confusion
    if user.effects[PBEffects::Confusion] > 0 && !user.hasActiveAbility?(:ROUNDRECORD)
      target.pbConfuse if target.pbCanConfuse?(user, false, self)
      user.pbCureConfusion
      @battle.pbDisplay(_INTL("{1} snapped out of its confusion.", user.pbThis))
    end
    # Attract
    if user.effects[PBEffects::Attract] >= 0
      target.pbAttract(user) if target.pbCanAttract?(user, false)
      user.pbCureAttract
      @battle.pbDisplay(_INTL("{1} got over its infatuation.", user.pbThis))
    end
    # Stat debuffs
    GameData::Stat.each_battle do |s|
      if user.stages[s.id] < 0
        target.stages[s.id] = user.stages[s.id] if target.stages[s.id] > user.stages[s.id]
        user.stages[s.id] = 0
        @battle.pbDisplay(_INTL("{1} passed on its lowered {2} to {3}!", user.pbThis, s.real_name, target.pbThis(true)))
      end
    end
  end
end

#===============================================================================
# User passes its berry effect to the target, if it's holding a berry. Fails
# if the user is not holding a berry. (Berry Share)
#===============================================================================
class Battle::Move::GiveUserBerryEffectToTarget < Battle::Move
  def pbMoveFailed?(user, targets)
    if user.item.nil? || !user.item.is_berry?
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    @battle.pbDisplay(_INTL("{1} shared its {2} with {3}!", user.pbThis, user.itemName, target.pbThis(true)))
    target.pbHeldItemTriggerCheck(user.item, false)
  end
end

#===============================================================================
# Cures user of burn, poison and paralysis. (Refresh)
#===============================================================================
class Battle::Move::CureUserBurnPoisonParalysis < Battle::Move
  def canSnatch?; return true; end

  def pbMoveFailed?(user, targets)
    if ![:BURN, :POISON, :PARALYSIS].include?(user.status)
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbEffectGeneral(user)
    old_status = user.status
    user.pbCureStatus(false)
    case old_status
    when :BURN
      @battle.pbDisplay(_INTL("{1} healed its burn!", user.pbThis))
    when :POISON
      @battle.pbDisplay(_INTL("{1} cured its poisoning!", user.pbThis))
    when :PARALYSIS
      @battle.pbDisplay(_INTL("{1} cured its paralysis!", user.pbThis))
    end
  end
end

#===============================================================================
# Cures all party Pokémon of permanent status problems. (Aromatherapy, Heal Bell)
#===============================================================================
# NOTE: In Gen 5, this move should have a target of UserSide, while in Gen 6+ it
#       should have a target of UserAndAllies. This is because, in Gen 5, this
#       move shouldn't call def pbSuccessCheckAgainstTarget for each Pokémon
#       currently in battle that will be affected by this move (i.e. allies
#       aren't protected by their substitute/ability/etc., but they are in Gen
#       6+). We achieve this by not targeting any battlers in Gen 5, since
#       pbSuccessCheckAgainstTarget is only called for targeted battlers.
class Battle::Move::CureUserPartyStatus < Battle::Move
  def canSnatch?;          return true; end
  def worksWithNoTargets?; return true; end

  def pbMoveFailed?(user, targets)
    has_effect = @battle.allSameSideBattlers(user, true).any? { |b| b.status != :NONE }
    if !has_effect
      has_effect = @battle.pbParty(user.index).any? { |pkmn| pkmn&.able? && pkmn.status != :NONE }
    end
    if !has_effect
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    return target.status == :NONE
  end

  def pbAromatherapyHeal(pkmn, battler = nil)
    oldStatus = (battler) ? battler.status : pkmn.status
    curedName = (battler) ? battler.pbThis : pkmn.name
    if battler
      battler.pbCureStatus(false)
    else
      pkmn.status      = :NONE
      pkmn.statusCount = 0
    end
    case oldStatus
    when :SLEEP
      @battle.pbDisplay(_INTL("{1} was woken from sleep.", curedName))
    when :POISON
      @battle.pbDisplay(_INTL("{1} was cured of its poisoning.", curedName))
    when :BURN
      @battle.pbDisplay(_INTL("{1}'s burn was healed.", curedName))
    when :PARALYSIS
      @battle.pbDisplay(_INTL("{1} was cured of paralysis.", curedName))
    when :FROZEN
      @battle.pbDisplay(_INTL("{1} was thawed out.", curedName))
    end
  end

  def pbEffectAgainstTarget(user, target)
    # Cure all Pokémon in battle on the user's side.
    pbAromatherapyHeal(target.pokemon, target)
  end

  def pbEffectGeneral(user)
    # Cure all Pokémon in battle on the user's side. For the benefit of the Gen
    # 5 version of this move, to make Pokémon out in battle get cured first.
    if pbTarget(user) == :UserSide
      @battle.allSameSideBattlers(user, true).each do |b|
        pbAromatherapyHeal(b.pokemon, b) if b.status != :NONE
      end
    end
    # Cure all Pokémon in the user's and partner trainer's party.
    # NOTE: This intentionally affects the partner trainer's inactive Pokémon
    #       too.
    @battle.pbParty(user.index).each_with_index do |pkmn, i|
      next if !pkmn || !pkmn.able? || pkmn.status == :NONE
      next if @battle.pbFindBattler(i, user)   # Skip Pokémon in battle
      pbAromatherapyHeal(pkmn)
    end
  end

  def pbShowAnimation(id, user, targets, hitNum = 0, showAnimation = true)
    super
    case @id
    when :AROMATHERAPY
      @battle.pbDisplay(_INTL("A soothing aroma wafted through the area!"))
    when :HEALBELL
      @battle.pbDisplay(_INTL("A bell chimed!"))
    end
  end
end

#===============================================================================
# For each Pokémon in the party, if it is a Poison-type, it is cured of
# permanent status problems and healed by a third of its total HP, otherwise it
# is poisoned. (Sludge Bath)
#===============================================================================
class Battle::Move::ForEachMemberInUserPartyPoisonMemberIfNotPoisonTypeElseCureMemberStatusAndHealMemberByThirdOfTotalHP < Battle::Move
  def canSnatch?;          return true; end
  def worksWithNoTargets?; return true; end

  def pbMoveFailed?(user, targets)
    has_effect = @battle.allSameSideBattlers(user, true).any? { |b| (b.pbHasType?(:POISON) && (b.status != :NONE || b.canHeal?)) || (!b.pbHasType?(:POISON) && b.pbCanPoison?(user, false, self)) }
    if !has_effect
      @battle.pbParty(user.index).each_with_index do |pkmn, i|
        next if !pkmn || !pkmn.able?
        next if @battle.pbFindBattler(i, user)   # Skip Pokémon in battle
        if (pkmn.hasType?(:POISON) && (pkmn.status != :NONE || pkmn.hp < pkmn.totalhp)) || (!pkmn.hasType?(:POISON) && pkmn.status == :NONE)
          has_effect = true
          break
        end
      end
    end
    if !has_effect
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    if target.pbHasType?(:POISON)
      return target.status == :NONE && !target.canHeal?
    else
      return !target.pbCanPoison?(user, false, self)
    end
  end

  def sludgeBathEffect(user, pkmn, battler = nil)
    has_poison_type = battler ? battler.pbHasType?(:POISON) : pkmn.hasType?(:POISON)
    if has_poison_type
      # Cure status
      oldStatus = (battler) ? battler.status : pkmn.status
      if oldStatus != :NONE
        curedName = (battler) ? battler.pbThis : pkmn.name
        if battler
          battler.pbCureStatus(false)
        else
          pkmn.status      = :NONE
          pkmn.statusCount = 0
        end
        case oldStatus
        when :SLEEP
          @battle.pbDisplay(_INTL("{1} was woken from sleep.", curedName))
        when :POISON
          @battle.pbDisplay(_INTL("{1} was cured of its poisoning.", curedName))
        when :BURN
          @battle.pbDisplay(_INTL("{1}'s burn was healed.", curedName))
        when :PARALYSIS
          @battle.pbDisplay(_INTL("{1} was cured of paralysis.", curedName))
        when :FROZEN
          @battle.pbDisplay(_INTL("{1} was thawed out.", curedName))
        end
      end
      # Heal
      restoreHP = battler ? (battler.totalhp / 3.0).round : (pkmn.totalhp / 3.0).round
      if battler
        if battler.canHeal? && battler.pbRecoverHP(restoreHP, true, true, true) > 0
          @battle.pbDisplay(_INTL("{1}'s HP was restored.", battler.pbThis))
        end
      elsif (pkmn.hp < pkmn.totalhp) && pbItemRestoreHP(pkmn, restoreHP) > 0
        @battle.pbDisplay(_INTL("{1}'s HP was restored.", pkmn.name))
      end
    else
      # Poison
      if battler
        battler.pbPoison(user) if battler.pbCanPoison?(user, false, self)
      elsif pkmn.status == :NONE
        pkmn.status = :POISON
        @battle.pbDisplay(_INTL("{1} was poisoned!", pkmn.name))
      end
    end
  end

  def pbEffectAgainstTarget(user, target)
    # Sludge Bath all Pokémon in battle on the user's side.
    sludgeBathEffect(user, target.pokemon, target)
  end

  def pbEffectGeneral(user)
    # Sludge Bath all Pokémon in the user's and partner trainer's party.
    # NOTE: This intentionally affects the partner trainer's inactive Pokémon
    #       too.
    @battle.pbParty(user.index).each_with_index do |pkmn, i|
      next if !pkmn || !pkmn.able?
      next if @battle.pbFindBattler(i, user)   # Skip Pokémon in battle
      sludgeBathEffect(user, pkmn)
    end
  end
end

#===============================================================================
# The user sacrifices half their max HP and donates it to their party members
# equally. (Energy Share)
#===============================================================================
class Battle::Move::LoseHalfOfTotalHPAndHealPartyMembers < Battle::Move
  def canSnatch?;          return true; end
  def worksWithNoTargets?; return true; end

  def pbMoveFailed?(user, targets)
    hpLoss = [user.totalhp / 2, 1].max
    if user.hp <= hpLoss
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    has_effect = @battle.allSameSideBattlers(user, true).any? { |b| b.index != user.index && b.canHeal? }
    if !has_effect
      @battle.pbParty(user.index).each_with_index do |pkmn, i|
        next if !pkmn
        next if @battle.pbFindBattler(i, user)   # Skip Pokémon in battle
        if pkmn.hp < pkmn.totalhp
          has_effect = true
          break
        end
      end
    end
    if !has_effect
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    # Get count of Pokémon that would get a share of the user's HP.
    count = @battle.allSameSideBattlers(user, true).count { |b| b.index != user.index && b.canHeal? }
    @battle.pbParty(user.index).each_with_index do |pkmn, i|
      next if !pkmn
      next if @battle.pbFindBattler(i, user)   # Skip Pokémon in battle
      count += 1 if pkmn.hp < pkmn.totalhp
    end
    # Calculate heal amount per Pokémon.
    @heal_amount_per_pokemon = ([user.totalhp / 2, 1].max / count.to_f).round
    return false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    return user.index == target.index || !target.canHeal?
  end

  def commonEffectOnTarget(user, pkmn, battler = nil)
    if battler
      if battler.canHeal? && battler.pbRecoverHP(@heal_amount_per_pokemon, true, true, true) > 0
        @battle.pbDisplay(_INTL("{1}'s HP was restored.", battler.pbThis))
      end
    elsif (pkmn.hp < pkmn.totalhp) && pbItemRestoreHP(pkmn, @heal_amount_per_pokemon) > 0
      @battle.pbDisplay(_INTL("{1}'s HP was restored.", pkmn.name))
    end
  end

  def pbEffectAgainstTarget(user, target)
    # Affect all Pokémon in battle on the user's side.
    commonEffectOnTarget(user, target.pokemon, target)
  end

  def pbEffectGeneral(user)
    hpLoss = [user.totalhp / 2, 1].max
    user.pbReduceHP(hpLoss, false, false)
    @battle.pbDisplay(_INTL("{1} cut its own HP and shared it with the rest of its team!", user.pbThis))
    user.pbItemHPHealCheck
    # Affect all Pokémon in the user's and partner trainer's party.
    # NOTE: This intentionally affects the partner trainer's inactive Pokémon
    #       too.
    @battle.pbParty(user.index).each_with_index do |pkmn, i|
      next if !pkmn || !pkmn.able?
      next if @battle.pbFindBattler(i, user)   # Skip Pokémon in battle
      commonEffectOnTarget(user, pkmn)
    end
  end
end

#===============================================================================
# Cures the target's burn. (Sparkling Aria)
#===============================================================================
class Battle::Move::CureTargetBurn < Battle::Move
  def pbAdditionalEffect(user, target)
    return if target.fainted? || target.damageState.substitute
    return if !target.affectedByAdditionalEffects?
    return if target.status != :BURN
    target.pbCureStatus
  end
end

#===============================================================================
# Cures the target's sleep. Has a chance to freeze the target. (Cold Shower)
#===============================================================================
class Battle::Move::CureTargetSleepFreezeTarget < Battle::Move
  def pbAddTarget(targets, user)
    # Should not target itself.
    targets.reject! {|t| t.index == user.index}
  end

  def pbAdditionalEffect(user, target)
    return if target.fainted? || target.damageState.substitute
    return if !target.affectedByAdditionalEffects?
    target.pbCureStatus if target.status == :SLEEP
    if target.pbCanFreeze?(user, false, self) && @battle.pbRandom(100) < 10
      target.pbFreeze
    end
  end
end

#===============================================================================
# Safeguards the user's side from being inflicted with status problems.
# (Safeguard, Pollen Shield)
#===============================================================================
class Battle::Move::StartUserSideImmunityToInflictedStatus < Battle::Move
  def canSnatch?; return true; end

  def pbMoveFailed?(user, targets)
    if user.pbOwnSide.effects[PBEffects::Safeguard] > 0
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbEffectGeneral(user)
    user.pbOwnSide.effects[PBEffects::Safeguard] = 5
    user.pbOwnSide.effects[PBEffects::SafeguardMoveName] = self.name
    case @id
    when :POLLENSHIELD
      @battle.pbDisplay(_INTL("{1} became surrounded by pollen!", user.pbTeam))
    else
      @battle.pbDisplay(_INTL("{1} became cloaked in a mystical veil!", user.pbTeam))
    end
  end
end

#===============================================================================
# Causes the target to flinch.
#===============================================================================
class Battle::Move::FlinchTarget < Battle::Move
  def flinchingMove?; return true; end

  def pbEffectAgainstTarget(user, target)
    return if damagingMove?
    target.pbFlinch(user)
  end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    target.pbFlinch(user)
  end
end

#===============================================================================
# Causes the target to flinch. Fails if the user is not asleep. (Snore)
#===============================================================================
class Battle::Move::FlinchTargetFailsIfUserNotAsleep < Battle::Move::FlinchTarget
  def usableWhenAsleep?; return true; end

  def pbMoveFailed?(user, targets)
    if !user.asleep?
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end
end

#===============================================================================
# Causes the target to flinch. Fails if this isn't the user's first turn.
# (Fake Out)
#===============================================================================
class Battle::Move::FlinchTargetFailsIfNotUserFirstTurn < Battle::Move::FlinchTarget
  def pbMoveFailed?(user, targets)
    if user.turnCount > 1
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end
end

#===============================================================================
# Causes the target to flinch. Fails if the target is not about to use a
# priority move this turn. (Upper Hand)
#===============================================================================
class Battle::Move::FlinchTargetFailsIfTargetNotUsingPriorityMove < Battle::Move::FlinchTarget
  def pbMoveFailed?(user, targets)
    failed = true
    targets.each do |target|
      choice = @battle.choices[target.index]
      failed = false if !target.movedThisRound? && choice[0] == :UseMove && choice[2].damagingMove? && choice[4] > 0
    end
    if failed
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end
end

#===============================================================================
# Power is doubled if the target is using Bounce, Fly or Sky Drop. Hits some
# semi-invulnerable targets. May make the target flinch. (Twister)
#===============================================================================
class Battle::Move::FlinchTargetDoublePowerIfTargetInSky < Battle::Move::FlinchTarget
  def hitsFlyingTargets?; return true; end

  def pbBaseDamage(baseDmg, user, target)
    baseDmg *= 2 if target.inTwoTurnAttack?("TwoTurnAttackInvulnerableInSky",
                                            "TwoTurnAttackInvulnerableInSkyParalyzeTarget",
                                            "TwoTurnAttackInvulnerableInSkyTargetCannotAct") ||
                    target.effects[PBEffects::SkyDrop] >= 0 ||
                    target.effects[PBEffects::AirSupportTurnCount] > 0
    return baseDmg
  end
end

#===============================================================================
# Causes the target to flinch, only if the target's Special Attack is less than
# 70. (Shimmer Shot)
#===============================================================================
class Battle::Move::FlinchTargetIfTargetSpAtkLessThan70 < Battle::Move::FlinchTarget
  def pbEffectAgainstTarget(user, target)
    return if target.spatk >= 70
    super
  end

  def pbAdditionalEffect(user, target)
    return if target.spatk >= 70
    super
  end
end

#===============================================================================
# Confuses the target.
#===============================================================================
class Battle::Move::ConfuseTarget < Battle::Move
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    return false if damagingMove?
    return !target.pbCanConfuse?(user, show_message, self)
  end

  def pbEffectAgainstTarget(user, target)
    return if damagingMove?
    target.pbConfuse
  end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    return if !target.pbCanConfuse?(user, false, self)
    target.pbConfuse
  end
end

#===============================================================================
# Confuses the target if the target's stat(s) were raised earlier this turn.
# (Alluring Voice)
#===============================================================================
class Battle::Move::ConfuseTargetIfTargetStatsRaisedThisTurn < Battle::Move::ConfuseTarget
  def pbAdditionalEffect(user, target)
    super if target.statsRaisedThisRound
  end
end

#===============================================================================
# Confuses the target. Accuracy perfect in rain, 50% in sunshine. Hits some
# semi-invulnerable targets. (Hurricane)
#===============================================================================
class Battle::Move::ConfuseTargetAlwaysHitsInRainHitsTargetInSky < Battle::Move::ConfuseTarget
  def hitsFlyingTargets?; return true; end

  def pbBaseAccuracy(user, target)
    return 50 if user.hasActiveAbility?(:MEGASOL)
    case target.effectiveWeather
    when :Sun, :HarshSun
      return 50
    when :Rain, :HeavyRain, :Thunderstorm
      return 0
    end
    return super
  end
end

#===============================================================================
# Confuses the target. If attack misses, user takes crash damage of 1/2 of max
# HP. (Axe Kick)
#===============================================================================
class Battle::Move::ConfuseTargetCrashDamageIfFails < Battle::Move::ConfuseTarget
  def recoilMove?; return true; end

  def pbCrashDamage(user)
    return if !user.takesIndirectDamage?
    @battle.pbDisplay(_INTL("{1} kept going and crashed!", user.pbThis))
    @battle.scene.pbDamageAnimation(user)
    user.pbReduceHP(user.totalhp / 2, false)
    user.pbItemHPHealCheck
    user.pbFaint if user.fainted?
  end
end

#===============================================================================
# Confuses the target and possibly the user. (Space Out)
#===============================================================================
class Battle::Move::ConfuseTargetAndPossiblyUser < Battle::Move::ConfuseTarget
  def pbEffectGeneral(user)
    super
    user.pbConfuseSelf if user.pbCanConfuseSelf?(false) && @battle.pbRandom(2) == 0
  end
end

#===============================================================================
# Confuses the target and the user. (Foul Odor)
#===============================================================================
class Battle::Move::ConfuseTargetAndUser < Battle::Move::ConfuseTarget
  def pbEffectGeneral(user)
    super
    user.pbConfuseSelf if user.pbCanConfuseSelf?(false)
  end
end

#===============================================================================
# Confuses the target. 100% chance of confusion in rain. (Tornado Tackle)
#===============================================================================
class Battle::Move::ConfuseTargetAlwaysInRain < Battle::Move::ConfuseTarget
  def pbAdditionalEffectChance(user, target, effectChance = 0)
    return 100 if [:Rain, :HeavyRain, :Thunderstorm].include?(user.effectiveWeather) && !user.hasActiveAbility?(:MEGASOL)
    return super
  end
end

#===============================================================================
# Confuses or poisons the target. (Foul Gas)
#===============================================================================
class Battle::Move::ConfuseTargetOrPoisonTarget < Battle::Move
  def canMagicCoat?; return true; end

  def initialize(battle, move)
    super
    @toxic = false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    return false if damagingMove?
    if !target.pbCanConfuse?(user, false, self) &&
       !target.pbCanPoison?(user, false, self)
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    return if damagingMove?
    inflictRandomStatusOnTarget(user, target, [:CONFUSE, :POISON])
  end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    inflictRandomStatusOnTarget(user, target, [:CONFUSE, :POISON])
  end
end

#===============================================================================
# Confuses the target. May cause the target to flinch. (Magic Fang)
#===============================================================================
class Battle::Move::ConfuseFlinchTarget < Battle::Move
  def flinchingMove?; return true; end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    chance = pbAdditionalEffectChance(user, target, 10)
    return if chance == 0
    if target.pbCanConfuse?(user, false, self) && @battle.pbRandom(100) < chance
      target.pbConfuse(user)
    end
    target.pbFlinch(user) if @battle.pbRandom(100) < chance
  end
end

#===============================================================================
# Confuses and poisons the target. (Venom Powder)
#===============================================================================
class Battle::Move::ConfusePoisonTarget < Battle::Move
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    return false if damagingMove?
    if !target.pbCanConfuse?(user, false, self) &&
       !target.pbCanPoison?(user, false, self)
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    return if damagingMove?
    target.pbConfuse(user) if target.pbCanConfuse?(user, false, self)
    target.pbPoison(user) if target.pbCanPoison?(user, false, self)
  end
end

#===============================================================================
# Confuses the user. (Tantrum, Headache)
#===============================================================================
class Battle::Move::ConfuseUser < Battle::Move
  def pbMoveFailed?(user, targets)
    return true if statusMove? && user.effects[PBEffects::Confusion] == 0 && !user.pbCanConfuseSelf?(true)
    return false
  end

  def pbEffectGeneral(user)
    super
    if statusMove? || @battle.pbRandom(100) < @addlEffect
      if user.pbCanConfuseSelf?(false)
        confuse_msg = nil
        headache_messages = [
          _INTL("{1} thought hard about if ketchup is a smoothie.", user.pbThis),
          _INTL("{1} worried about their consiousness when it's stored in a computer.", user.pbThis),
          _INTL("{1} tripped and smacked their noggin.", user.pbThis),
          _INTL("{1} wondered how to know if they love someone when they've never loved before.", user.pbThis),
          _INTL("{1} feared that the {1} that goes into the Pokéball is not the {1} that comes out.", user.pbThis),
          _INTL("{1} gazed into the abyss, and the abyss gazed back.", user.pbThis),
          _INTL("{1} wonders if the true pocket monster is man.", user.pbThis),
          _INTL("{1} realizes there is no {1}. There is only {1}'s perceptions.", user.pbThis),
          _INTL("{1} thinks too hard about what they want for lunch.", user.pbThis),
          _INTL("{1} forgot to eat breakfast.", user.pbThis),
          _INTL("{1} realized they left the oven on!", user.pbThis),
          _INTL("{1} can't believe it's not butter!", user.pbThis),
          _INTL("{1} wonders if electric sheep dream of androids.", user.pbThis),
        ]
        confuse_msg = headache_messages.sample if @id == :HEADACHE
        user.pbConfuseSelf(confuse_msg)
      elsif @id == :HEADACHE && user.effects[PBEffects::Confusion] > 0
        user.effects[PBEffects::Confusion] += 1
        @battle.pbDisplay(_INTL("{1} became even more confused!", user.pbThis))
      elsif statusMove?
        @battle.pbDisplay(_INTL("But it failed!"))
      end
    end
  end
end

#===============================================================================
# Confuses the user even before the move is used. (Ravage)
#===============================================================================
class Battle::Move::ConfuseUserAtStart < Battle::Move
  # Effect is handled in pbUseMove
end

#===============================================================================
# Attracts the target. (Attract)
#===============================================================================
class Battle::Move::AttractTarget < Battle::Move
  def ignoresSubstitute?(user); return true; end
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    return false if damagingMove?
    return true if !target.pbCanAttract?(user, show_message)
    return true if pbMoveFailedAromaVeil?(user, target, show_message)
    return false
  end

  def pbEffectAgainstTarget(user, target)
    return if damagingMove?
    target.pbAttract(user)
  end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    target.pbAttract(user) if target.pbCanAttract?(user, false)
  end
end

#===============================================================================
# Inflicts a random status on the target. (Pixie Powder)
#===============================================================================
class Battle::Move::InflictRandomStatusOnTarget < Battle::Move
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    return false if damagingMove?
    if !target.pbCanBurn?(user, false, self) &&
       !target.pbCanParalyze?(user, false, self) &&
       !target.pbCanPoison?(user, false, self) &&
       !target.pbCanSleep?(user, false, self) &&
       !target.pbCanFreeze?(user, false, self) &&
       !target.pbCanConfuse?(user, false, self) &&
       !target.pbCanAttract?(user, false)
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    return if damagingMove?
    inflictRandomStatusOnTarget(user, target, [:BURN, :PARALYZE, :POISON, :SLEEP, :FREEZE, :CONFUSE, :ATTRACT])
  end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    inflictRandomStatusOnTarget(user, target, [:BURN, :PARALYZE, :POISON, :SLEEP, :FREEZE, :CONFUSE, :ATTRACT])
  end
end

#===============================================================================
# Inflicts a random status on the target EXCEPT Freeze. (Magic Dust,
# Strange Powder)
#===============================================================================
class Battle::Move::InflictRandomStatusOnTargetExceptFreeze < Battle::Move
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    return false if damagingMove?
    if !target.pbCanBurn?(user, false, self) &&
       !target.pbCanParalyze?(user, false, self) &&
       !target.pbCanPoison?(user, false, self) &&
       !target.pbCanSleep?(user, false, self) &&
       !target.pbCanConfuse?(user, false, self) &&
       !target.pbCanAttract?(user, false)
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    return if damagingMove?
    inflictRandomStatusOnTarget(user, target, [:BURN, :PARALYZE, :POISON, :SLEEP, :CONFUSE, :ATTRACT])
  end

  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    inflictRandomStatusOnTarget(user, target, [:BURN, :PARALYZE, :POISON, :SLEEP, :CONFUSE, :ATTRACT])
  end
end

#===============================================================================
# Changes user's type depending on the environment. (Camouflage)
#===============================================================================
class Battle::Move::SetUserTypesBasedOnEnvironment < Battle::Move
  def canSnatch?; return true; end

  def pbMoveFailed?(user, targets)
    if !user.canChangeType?
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    @newType = :NORMAL
    checkedTerrain = false
    case @battle.field.terrain
    when :Electric
      if GameData::Type.exists?(:ELECTRIC)
        @newType = :ELECTRIC
        checkedTerrain = true
      end
    when :Grassy
      if GameData::Type.exists?(:GRASS)
        @newType = :GRASS
        checkedTerrain = true
      end
    when :Misty
      if GameData::Type.exists?(:FAIRY)
        @newType = :FAIRY
        checkedTerrain = true
      end
    when :Psychic
      if GameData::Type.exists?(:PSYCHIC)
        @newType = :PSYCHIC
        checkedTerrain = true
      end
    when :Lava
      @newType = :FIRE
      checkedTerrain = true
    when :Crystal
      @newType = :CRYSTAL
      checkedTerrain = true
    when :Icy
      @newType = :ICE
      checkedTerrain = true
    when :Sticky
      @newType = :POISON
      checkedTerrain = true
    end
    if !checkedTerrain
      case @battle.environment
      when :Grass, :TallGrass
        @newType = :GRASS
      when :MovingWater, :StillWater, :Puddle, :Underwater
        @newType = :WATER
      when :Cave
        @newType = :ROCK
      when :Rock, :Sand
        @newType = :GROUND
      when :Forest, :ForestGrass
        @newType = :BUG
      when :Snow, :Ice
        @newType = :ICE
      when :Volcano
        @newType = :FIRE
      when :Graveyard
        @newType = :GHOST
      when :Sky
        @newType = :FLYING
      when :Space
        @newType = :DRAGON
      when :UltraSpace
        @newType = :PSYCHIC
      end
    end
    @newType = :NORMAL if !GameData::Type.exists?(@newType)
    if !GameData::Type.exists?(@newType) || !user.pbHasOtherType?(@newType)
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbEffectGeneral(user)
    user.pbChangeTypes(@newType)
    typeName = GameData::Type.get(@newType).name
    @battle.pbDisplay(_INTL("{1}'s type changed to {2}!", user.pbThis, typeName))
  end
end

#===============================================================================
# Changes user's type to a random one that resists/is immune to the last move
# used by the target. (Conversion 2)
#===============================================================================
class Battle::Move::SetUserTypesToResistLastAttack < Battle::Move
  def ignoresSubstitute?(user); return true; end

  def pbMoveFailed?(user, targets)
    if !user.canChangeType?
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    if !target.lastMoveUsed || !target.lastMoveUsedType ||
       GameData::Type.get(target.lastMoveUsedType).pseudo_type
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    @newTypes = []
    GameData::Type.each do |t|
      next if t.pseudo_type || user.pbHasType?(t.id) ||
              !Effectiveness.resistant_type?(target.lastMoveUsedType, t.id)
      @newTypes.push(t.id)
    end
    if @newTypes.length == 0
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectGeneral(user)
    newType = @newTypes[@battle.pbRandom(@newTypes.length)]
    user.pbChangeTypes(newType)
    typeName = GameData::Type.get(newType).name
    @battle.pbDisplay(_INTL("{1}'s type changed to {2}!", user.pbThis, typeName))
  end
end

#===============================================================================
# User copies target's types. (Reflect Type)
#===============================================================================
class Battle::Move::SetUserTypesToTargetTypes < Battle::Move
  def ignoresSubstitute?(user); return true; end

  def pbMoveFailed?(user, targets)
    if !user.canChangeType?
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    newTypes = target.pbTypes(true)
    if newTypes.length == 0   # Target has no type to copy
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    if user.pbTypes == target.pbTypes &&
       user.effects[PBEffects::Type3] == target.effects[PBEffects::Type3]
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    user.pbChangeTypes(target)
    @battle.pbDisplay(_INTL("{1}'s type changed to match {2}'s!",
                            user.pbThis, target.pbThis(true)))
  end
end

#===============================================================================
# Changes user's type to that of a random user's move, except a type the user
# already has (even partially), OR changes to the user's first move's type.
# (Conversion)
#===============================================================================
class Battle::Move::SetUserTypesToUserMoveType < Battle::Move
  def canSnatch?; return true; end

  def pbMoveFailed?(user, targets)
    if !user.canChangeType?
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    userTypes = user.pbTypes(true)
    @newTypes = []
    user.eachMoveWithIndex do |m, i|
      break if Settings::MECHANICS_GENERATION >= 6 && i > 0
      next if GameData::Type.get(m.type).pseudo_type
      next if userTypes.include?(m.type)
      @newTypes.push(m.type) if !@newTypes.include?(m.type)
    end
    if @newTypes.length == 0
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbEffectGeneral(user)
    newType = @newTypes[@battle.pbRandom(@newTypes.length)]
    user.pbChangeTypes(newType)
    typeName = GameData::Type.get(newType).name
    @battle.pbDisplay(_INTL("{1}'s type changed to {2}!", user.pbThis, typeName))
  end
end

#===============================================================================
# User and target swap types. (Role Reversal)
#===============================================================================
class Battle::Move::UserTargetSwapTypes < Battle::Move
  def ignoresSubstitute?(user); return true; end

  def pbMoveFailed?(user, targets)
    if !user.canChangeType?
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    if !target.canChangeType?
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    newTypes = target.pbTypes(true)
    if newTypes.length == 0   # Target has no type to copy
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    if user.pbTypes == target.pbTypes &&
       user.effects[PBEffects::Type3] == target.effects[PBEffects::Type3]
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    old_user_types = user.pbTypes(false)
    old_user_type3 = user.effects[PBEffects::Type3]
    user.pbChangeTypes(target)
    target.pbChangeTypes([old_user_types, old_user_type3])
    @battle.pbDisplay(_INTL("{1} swapped types with {2}!",
                            user.pbThis, target.pbThis(true)))
  end
end

#===============================================================================
# The target's types become Psychic. (Magic Powder)
#===============================================================================
class Battle::Move::SetTargetTypesToPsychic < Battle::Move
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    if !target.canChangeType? || !GameData::Type.exists?(:PSYCHIC) ||
       !target.pbHasOtherType?(:PSYCHIC) || !target.affectedByPowder?
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    target.pbChangeTypes(:PSYCHIC)
    typeName = GameData::Type.get(:PSYCHIC).name
    @battle.pbDisplay(_INTL("{1}'s type changed to {2}!", target.pbThis, typeName))
  end
end

#===============================================================================
# Target becomes Water type. (Soak)
#===============================================================================
class Battle::Move::SetTargetTypesToWater < Battle::Move
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    if !target.canChangeType? || !GameData::Type.exists?(:WATER) ||
       !target.pbHasOtherType?(:WATER)
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    target.pbChangeTypes(:WATER)
    typeName = GameData::Type.get(:WATER).name
    @battle.pbDisplay(_INTL("{1}'s type changed to {2}!", target.pbThis, typeName))
  end
end

#===============================================================================
# Gives target the Ghost type. (Trick-or-Treat)
#===============================================================================
class Battle::Move::AddGhostTypeToTarget < Battle::Move
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    if !GameData::Type.exists?(:GHOST) || target.pbHasType?(:GHOST) || !target.canChangeType?
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    target.effects[PBEffects::Type3] = :GHOST
    typeName = GameData::Type.get(:GHOST).name
    @battle.pbDisplay(_INTL("{1} transformed into the {2} type!", target.pbThis, typeName))
  end
end

#===============================================================================
# Gives target the Grass type. (Forest's Curse)
#===============================================================================
class Battle::Move::AddGrassTypeToTarget < Battle::Move
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    if !GameData::Type.exists?(:GRASS) || target.pbHasType?(:GRASS) || !target.canChangeType?
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    target.effects[PBEffects::Type3] = :GRASS
    typeName = GameData::Type.get(:GRASS).name
    @battle.pbDisplay(_INTL("{1} transformed into the {2} type!", target.pbThis, typeName))
  end
end

#===============================================================================
# Gives user the Steel type. (Advanced Armor)
#===============================================================================
class Battle::Move::AddSteelTypeToUser < Battle::Move
  def pbMoveFailed?(user, targets)
    if user.pbHasType?(:STEEL) || !user.canChangeType?
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbEffectGeneral(user)
    user.effects[PBEffects::Type3] = :STEEL
    typeName = GameData::Type.get(:STEEL).name
    @battle.pbDisplay(_INTL("{1} transformed into the {2} type!", user.pbThis, typeName))
  end
end

#===============================================================================
# User loses their Fire type. Fails if user is not Fire-type. (Burn Up)
#===============================================================================
class Battle::Move::UserLosesFireType < Battle::Move
  def pbMoveFailed?(user, targets)
    if !user.pbHasType?(:FIRE)
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbEffectAfterAllHits(user, target)
    if !user.effects[PBEffects::BurnUp]
      user.effects[PBEffects::BurnUp] = true
      @battle.pbDisplay(_INTL("{1} burned itself out!", user.pbThis))
    end
  end
end

#===============================================================================
# User loses their Electric type. Fails if user is not Electric-type.
# (Double Shock)
#===============================================================================
class Battle::Move::UserLosesElectricType < Battle::Move
  def pbMoveFailed?(user, targets)
    if !user.pbHasType?(:ELECTRIC)
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbEffectAfterAllHits(user, target)
    if !user.effects[PBEffects::DoubleShock]
      user.effects[PBEffects::DoubleShock] = true
      @battle.pbDisplay(_INTL("{1} used up all its electricity!", user.pbThis))
    end
  end
end

#===============================================================================
# Target's second type is replaced with Crystal, it becomes confused, and
# loses 30% of its HP. (Crystal Curse)
#===============================================================================
class Battle::Move::ReplaceTargetSecondTypeWithCrystalTypeAndConfuseTargetAndLowerTargetHP30Percent < Battle::Move
  def ignoresSubstitute?(user); return true; end
  def canMagicCoat?; return true; end

  def pbEffectAgainstTarget(user, target)
    if target.canChangeType? && !target.pbHasType?(:CRYSTAL)
      previous_second_type = target.types[1]
      target.types[1] = :CRYSTAL
      typeName = GameData::Type.get(:CRYSTAL).name
      if previous_second_type.nil?
        @battle.pbDisplay(_INTL("{1} transformed into the {2} type!", target.pbThis, typeName))
      else
        @battle.pbDisplay(_INTL("{1}'s second type was replaced with the {2} type!", target.pbThis, typeName))
      end
    end
    target.pbConfuse if target.pbCanConfuse?(user, false, self)
    target.pbReduceHP(target.totalhp * 3 / 10)
  end
end

#===============================================================================
# Target's ability becomes Simple. (Simple Beam)
#===============================================================================
class Battle::Move::SetTargetAbilityToSimple < Battle::Move
  def canMagicCoat?; return true; end

  def pbMoveFailed?(user, targets)
    if !GameData::Ability.exists?(:SIMPLE)
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    if (target.unlosableAbility? &&
       !([:COMMANDER].include?(target.ability_id) && !target.hasActiveItem?(:ABILITYSHIELD))) ||
       [:SIMPLE, :TRUANT].include?(target.ability_id)
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    @battle.pbShowAbilitySplash(target, true, false)
    oldAbil = target.ability
    target.ability = :SIMPLE
    @battle.pbReplaceAbilitySplash(target)
    @battle.pbDisplay(_INTL("{1} acquired {2}!", target.pbThis, target.abilityName))
    @battle.pbHideAbilitySplash(target)
    target.pbOnLosingAbility(oldAbil)
    target.pbTriggerAbilityOnGainingIt
  end
end

#===============================================================================
# Target's ability becomes Insomnia. (Worry Seed)
#===============================================================================
class Battle::Move::SetTargetAbilityToInsomnia < Battle::Move
  def canMagicCoat?; return true; end

  def pbMoveFailed?(user, targets)
    if !GameData::Ability.exists?(:INSOMNIA)
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    if target.unlosableAbility? || [:INSOMNIA, :TRUANT].include?(target.ability_id)
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    @battle.pbShowAbilitySplash(target, true, false)
    oldAbil = target.ability
    target.ability = :INSOMNIA
    @battle.pbReplaceAbilitySplash(target)
    @battle.pbDisplay(_INTL("{1} acquired {2}!", target.pbThis, target.abilityName))
    @battle.pbHideAbilitySplash(target)
    target.pbOnLosingAbility(oldAbil)
    target.pbTriggerAbilityOnGainingIt
  end
end

#===============================================================================
# User copies target's ability. (Role Play)
#===============================================================================
class Battle::Move::SetUserAbilityToTargetAbility < Battle::Move
  def ignoresSubstitute?(user); return true; end

  def pbMoveFailed?(user, targets)
    if user.unlosableAbility?
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    if !target.ability || user.ability == target.ability
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    if target.ungainableAbility? ||
       [:HADRONENGINE, :ORICHALCUMPULSE].include?(target.ability_id)
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    @battle.pbShowAbilitySplash(user, true, false)
    oldAbil = user.ability
    user.ability = target.ability
    @battle.pbReplaceAbilitySplash(user)
    @battle.pbDisplay(_INTL("{1} copied {2}'s {3}!",
                            user.pbThis, target.pbThis(true), target.abilityName))
    @battle.pbHideAbilitySplash(user)
    user.pbOnLosingAbility(oldAbil)
    user.pbTriggerAbilityOnGainingIt
  end
end

#===============================================================================
# Target copies user's ability. (Entrainment)
#===============================================================================
class Battle::Move::SetTargetAbilityToUserAbility < Battle::Move
  def canMagicCoat?; return true; end

  def pbMoveFailed?(user, targets)
    if !user.ability
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    if user.ungainableAbility?
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    if target.unlosableAbility? ||
       [:HADRONENGINE, :ORICHALCUMPULSE, :TRUANT].include?(target.ability_id)
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    @battle.pbShowAbilitySplash(target, true, false)
    oldAbil = target.ability
    target.ability = user.ability
    @battle.pbReplaceAbilitySplash(target)
    @battle.pbDisplay(_INTL("{1} acquired {2}!", target.pbThis, target.abilityName))
    @battle.pbHideAbilitySplash(target)
    target.pbOnLosingAbility(oldAbil)
    target.pbTriggerAbilityOnGainingIt
  end
end

#===============================================================================
# User and target swap abilities. (Skill Swap)
#===============================================================================
class Battle::Move::UserTargetSwapAbilities < Battle::Move
  def ignoresSubstitute?(user); return true; end

  def pbMoveFailed?(user, targets)
    if !user.ability
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    if user.unlosableAbility?
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    if user.ungainableAbility? ||
       [:HADRONENGINE, :ORICHALCUMPULSE].include?(user.ability_id)
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    if !target.ability ||
       (user.ability == target.ability && Settings::MECHANICS_GENERATION <= 5)
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    if target.unlosableAbility?
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    if target.ungainableAbility? ||
       [:HADRONENGINE, :ORICHALCUMPULSE].include?(target.ability_id)
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    if user.opposes?(target)
      @battle.pbShowAbilitySplash(user, false, false)
      @battle.pbShowAbilitySplash(target, true, false)
    end
    oldUserAbil   = user.ability
    oldTargetAbil = target.ability
    user.ability   = oldTargetAbil
    target.ability = oldUserAbil
    if user.opposes?(target)
      @battle.pbReplaceAbilitySplash(user)
      @battle.pbReplaceAbilitySplash(target)
    end
    if Battle::Scene::USE_ABILITY_SPLASH
      @battle.pbDisplay(_INTL("{1} swapped Abilities with its target!", user.pbThis))
    else
      @battle.pbDisplay(_INTL("{1} swapped its {2} Ability with its target's {3} Ability!",
                              user.pbThis, target.abilityName, user.abilityName))
    end
    if user.opposes?(target)
      @battle.pbHideAbilitySplash(user)
      @battle.pbHideAbilitySplash(target)
    end
    user.pbOnLosingAbility(oldUserAbil)
    target.pbOnLosingAbility(oldTargetAbil)
    user.pbTriggerAbilityOnGainingIt
    target.pbTriggerAbilityOnGainingIt
  end
end

#===============================================================================
# Target's ability is negated. (Gastro Acid)
#===============================================================================
class Battle::Move::NegateTargetAbility < Battle::Move
  def canMagicCoat?; return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    if target.unstoppableAbility? || target.ability == :COMMANDER ||
       target.effects[PBEffects::GastroAcid]
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    target.effects[PBEffects::GastroAcid] = true
    target.effects[PBEffects::Truant]     = false
    @battle.pbDisplay(_INTL("{1}'s Ability was suppressed!", target.pbThis))
    target.pbOnLosingAbility(target.ability, true)
  end
end

#===============================================================================
# Negates the target's ability while it remains on the field, if it has already
# performed its action this round. (Core Enforcer)
#===============================================================================
class Battle::Move::NegateTargetAbilityIfTargetActed < Battle::Move
  def pbEffectAgainstTarget(user, target)
    return if target.damageState.substitute || target.effects[PBEffects::GastroAcid]
    return if target.unstoppableAbility?
    return if @battle.choices[target.index][0] != :UseItem &&
              !((@battle.choices[target.index][0] == :UseMove ||
              @battle.choices[target.index][0] == :Shift) && target.movedThisRound?)
    target.effects[PBEffects::GastroAcid] = true
    target.effects[PBEffects::Truant]     = false
    @battle.pbDisplay(_INTL("{1}'s Ability was suppressed!", target.pbThis))
    target.pbOnLosingAbility(target.ability, true)
  end
end

#===============================================================================
# Negates the target's ability for 3 turns. (Stare)
#===============================================================================
class Battle::Move::NegateTargetAbilityForThreeTurns < Battle::Move
  def pbFailsAgainstTarget?(user, target, show_message)
    if target.fainted? || target.damageState.substitute || target.unstoppableAbility?
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    if target.effects[PBEffects::Stare] > 0
      @battle.pbDisplay(_INTL("{1} is already being stared at!", target.pbThis)) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    # Set trapping effect duration and info
    target.effects[PBEffects::Stare] = 3
    target.effects[PBEffects::Truant] = false
    # Message
    @battle.pbDisplay(_INTL("{1} is scared and can no longer use its ability!", target.pbThis))
    target.pbOnLosingAbility(target.ability)
  end
end

#===============================================================================
# Ignores all abilities that alter this move's success or damage.
# (Moongeist Beam, Sunsteel Strike)
#===============================================================================
class Battle::Move::IgnoreTargetAbility < Battle::Move
  def pbChangeUsageCounters(user, specialUsage)
    super
    @battle.moldBreaker = true if !specialUsage
  end
end

#===============================================================================
# For 5 rounds, user becomes airborne. (Magnet Rise, Ascension)
#===============================================================================
class Battle::Move::StartUserAirborne < Battle::Move
  def unusableInGravity?; return true; end
  def canSnatch?;         return true; end

  def pbMoveFailed?(user, targets)
    if user.effects[PBEffects::Ingrain] ||
       user.effects[PBEffects::SmackDown] ||
       user.effects[PBEffects::MagnetRise] > 0
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbEffectGeneral(user)
    user.effects[PBEffects::MagnetRise] = 5
    user.effects[PBEffects::MagnetRiseMove] = @id
    case @id
    when :ASCENSION
      @battle.pbDisplay(_INTL("{1} ascended into the air!", user.pbThis))
    else
      @battle.pbDisplay(_INTL("{1} levitated with electromagnetism!", user.pbThis))
    end
  end
end

#===============================================================================
# For a certain number of rounds, the user and its allies become airborne.
# Number of rounds depends on total weight of carried Pokemon. (Air Carry)
#===============================================================================
class Battle::Move::StartUserAndAlliesAirborneBasedOnWeight < Battle::Move
  def unusableInGravity?; return true; end

  def pbMoveFailed?(user, targets)
    # Cannot do an Air Carry itself if it's already part of another Air Carry.
    if user.effects[PBEffects::AirCarryUserIndex] >= 0
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    # Cannot pick up allies that are part of another Air Carry.
    return target.effects[PBEffects::AirCarryUserIndex] >= 0
  end

  def pbEffectAgainstTarget(user, target)
    target.effects[PBEffects::AirCarryUserIndex] = user.index
  end

  def pbEndOfMoveUsageEffect(user, targets, numHits, switchedBattlers)
    carried_ally_weight = targets.map {|b|
      (b.effects[PBEffects::AirCarryUserIndex] != user.index || user.index == b.index) ? 0 : b.pbWeight
    }.sum
    turns_carried = 5
    turns_carried = 4 if carried_ally_weight >= 500
    turns_carried = 3 if carried_ally_weight >= 1000
    turns_carried = 2 if carried_ally_weight >= 2000
    user.effects[PBEffects::AirCarryTurnCount] = turns_carried
    @battle.pbDisplay(_INTL("{1} lifted itself{2} off the ground!", user.pbThis, carried_ally_weight > 0 ? " and its allies" : ""))
  end
end

#===============================================================================
# The user's attacks will never miss, and will hit regardless of immunities.
# (Signal Boost)
#===============================================================================
class Battle::Move::StartUserBypassImmunityAndAccuracy < Battle::Move
  def canSnatch?; return true; end

  def pbMoveFailed?(user, targets)
    if user.effects[PBEffects::SignalBoostMoveActive]
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbEffectGeneral(user)
    user.effects[PBEffects::SignalBoostMoveActive] = true
    @battle.pbDisplay(_INTL("{1} amplified its signal output!", user.pbThis))
  end
end

#===============================================================================
# The user's Speed is increased by 3 stat stages and their attacks will never
# miss unless they are hit on the turn of use of this move, in which case, all
# hits will be critical hits for this turn. (Drop Guard)
#===============================================================================
class Battle::Move::StartUserNeverMissesUnlessHitThisTurn < Battle::Move
  def canSnatch?; return true; end

  def pbMoveFailed?(user, targets)
    if user.effects[PBEffects::DropGuardAccuracy]
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbEffectGeneral(user)
    user.effects[PBEffects::DropGuardActive] = true
    user.effects[PBEffects::DropGuardAccuracy] = true
    @battle.pbDisplay(_INTL("{1} dropped its guard to focus!", user.pbThis))
  end
end

#===============================================================================
# For 3 rounds, target becomes airborne and can always be hit. (Telekinesis)
#===============================================================================
class Battle::Move::StartTargetAirborneAndAlwaysHitByMoves < Battle::Move
  def unusableInGravity?; return true; end
  def canMagicCoat?;      return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    if target.effects[PBEffects::Ingrain] ||
       target.effects[PBEffects::SmackDown] ||
       target.effects[PBEffects::Telekinesis] > 0
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    if target.isSpecies?(:DIGLETT) ||
       target.isSpecies?(:DUGTRIO) ||
       target.isSpecies?(:SANDYGAST) ||
       target.isSpecies?(:PALOSSAND) ||
       (target.isSpecies?(:GENGAR) && target.mega?)
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    target.effects[PBEffects::Telekinesis] = 3
    @battle.pbDisplay(_INTL("{1} was hurled into the air!", target.pbThis))
  end
end

#===============================================================================
# Target will lose 8% of their max HP every turn. (Ringing Ring)
#===============================================================================
class Battle::Move::StartTargetRingingRing < Battle::Move
  def pbAdditionalEffect(user, target)
    return if !target.affectedByAdditionalEffects?
    return if target.damageState.substitute
    target.effects[PBEffects::RingingRing] = true
    @battle.pbDisplay(_INTL("{1} felt an intense ringing in its head!", target.pbThis))
  end
end

#===============================================================================
# For 5 rounds, the target will have 50% increased defense against Fire-type
# moves, but 75% decreased defense against Electric-type moves. Becomes 8 rounds
# if the user has Damp Rock. (Shower)
#===============================================================================
class Battle::Move::StartTargetShowerEffect < Battle::Move
  def canMagicCoat?;      return true; end

  def pbFailsAgainstTarget?(user, target, show_message)
    if target.effects[PBEffects::ShowerTurnCount] > 0
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    target.effects[PBEffects::ShowerTurnCount] = user.hasActiveItem?(:DAMPROCK) ? 8 : 5
    @battle.pbDisplay(_INTL("{1} was drenched!", target.pbThis))
  end
end

#===============================================================================
# For 5 rounds, any contact with the user results in a 30% chance to freeze the
# target or attacker. (Cold Steel)
#===============================================================================
class Battle::Move::StartUserColdSteel < Battle::Move
  def pbMoveFailed?(user, targets)
    if user.effects[PBEffects::ColdSteelTurnCount] > 0
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbEffectGeneral(user)
    user.effects[PBEffects::ColdSteelTurnCount] = 5
    @battle.pbDisplay(_INTL("{1} coated itself in a thin layer of ice!", user.pbThis))
  end
end

#===============================================================================
# For 5 rounds, the user's Attack and Special Attack are raised by 2 stages each
# whenever it scores a KO. (Dragon's Pride)
#===============================================================================
class Battle::Move::StartUserRaiseAtkSpAtk2WhenScoresKO < Battle::Move
  def pbMoveFailed?(user, targets)
    if user.effects[PBEffects::DragonsPrideTurnCount] > 0
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbEffectGeneral(user)
    user.effects[PBEffects::DragonsPrideTurnCount] = 5
    @battle.pbDisplay(_INTL("{1} roared a declaration of victory!", user.pbThis))
  end
end

#===============================================================================
# Hits airborne semi-invulnerable targets. (Sky Uppercut)
#===============================================================================
class Battle::Move::HitsTargetInSky < Battle::Move
  def hitsFlyingTargets?; return true; end
end

#===============================================================================
# Grounds the target while it remains active. Hits some semi-invulnerable
# targets. (Smack Down, Thousand Arrows)
#===============================================================================
class Battle::Move::HitsTargetInSkyGroundsTarget < Battle::Move
  def hitsFlyingTargets?; return true; end

  def pbCalcTypeModSingle(moveType, defType, user, target)
    return Effectiveness::NORMAL_EFFECTIVE_ONE if moveType == :GROUND && defType == :FLYING
    return super
  end

  def pbEffectAfterAllHits(user, target)
    return if target.fainted?
    return if target.damageState.unaffected || target.damageState.substitute
    return if target.inTwoTurnAttack?("TwoTurnAttackInvulnerableInSkyTargetCannotAct") ||
              target.effects[PBEffects::SkyDrop] >= 0   # Sky Drop
    return if !target.airborne? && !target.inTwoTurnAttack?("TwoTurnAttackInvulnerableInSky",
                                                            "TwoTurnAttackInvulnerableInSkyParalyzeTarget")
    target.effects[PBEffects::SmackDown] = true
    if target.inTwoTurnAttack?("TwoTurnAttackInvulnerableInSky",
                               "TwoTurnAttackInvulnerableInSkyParalyzeTarget")   # NOTE: Not Sky Drop.
      target.effects[PBEffects::TwoTurnAttack] = nil
      @battle.pbClearChoice(target.index) if !target.movedThisRound?
      @battle.scene.pbForceBattlerInvisibility(target.index, false)
    end
    target.effects[PBEffects::MagnetRise]  = 0
    target.effects[PBEffects::MagnetRiseMove] = nil
    target.effects[PBEffects::Telekinesis] = 0
    @battle.endAirCarryForBattlerAndAllies(target, target.effects[PBEffects::AirCarryTurnCount], false)
    target.effects[PBEffects::AirCarryUserIndex] = -1 # If it's a battler being carried by Air Carry
    target.effects[PBEffects::AirSupportTurnCount] = 0
    @battle.pbDisplay(_INTL("{1} fell straight down!", target.pbThis))
  end
end

#===============================================================================
# Grounds the target while it remains active. Hits some semi-invulnerable
# targets. Always super-effective against airborne targets. (Vine Takedown)
#===============================================================================
class Battle::Move::HitsTargetInSkyGroundsTargetSuperEffectiveAgainstAirborneTarget < Battle::Move::HitsTargetInSkyGroundsTarget
  def pbCalcTypeMod(movetype, user, target)
    ret = super
    if target.airborne? || target.inTwoTurnAttack?("TwoTurnAttackInvulnerableInSky",
                                                   "TwoTurnAttackInvulnerableInSkyParalyzeTarget")
      # If multiplier is 4x or more, keep that, otherwise minimum should be 2x.
      return [ret, Effectiveness::NORMAL_EFFECTIVE * Effectiveness::NORMAL_EFFECTIVE_ONE].max
    end
    return ret
  end
end

#===============================================================================
# For 5 rounds, increases gravity on the field. Pokémon cannot become airborne.
# (Gravity)
#===============================================================================
class Battle::Move::StartGravity < Battle::Move
  def pbMoveFailed?(user, targets)
    if @battle.field.effects[PBEffects::Gravity] > 0
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbEffectGeneral(user)
    @battle.field.effects[PBEffects::Gravity] = 5
    @battle.pbDisplay(_INTL("Gravity intensified!"))
    @battle.allBattlers(true).each do |b|
      showMessage = false
      if b.inTwoTurnAttack?("TwoTurnAttackInvulnerableInSky",
                            "TwoTurnAttackInvulnerableInSkyParalyzeTarget",
                            "TwoTurnAttackInvulnerableInSkyTargetCannotAct")
        b.effects[PBEffects::TwoTurnAttack] = nil
        @battle.pbClearChoice(b.index) if !b.movedThisRound?
        @battle.scene.pbForceBattlerInvisibility(target.index, false)
        showMessage = true
      end
      if b.effects[PBEffects::MagnetRise] > 0 ||
         b.effects[PBEffects::Telekinesis] > 0 ||
         b.effects[PBEffects::SkyDrop] >= 0 ||
         b.effects[PBEffects::AirSupportTurnCount] > 0
        b.effects[PBEffects::MagnetRise]  = 0
        b.effects[PBEffects::MagnetRiseMove] = nil
        b.effects[PBEffects::Telekinesis] = 0
        b.effects[PBEffects::SkyDrop]     = -1
        b.effects[PBEffects::AirSupportTurnCount] = 0
        showMessage = true
      end
      if b.effects[PBEffects::AirCarryUserIndex] >= 0
        @battle.endAirCarryForBattlerAndAllies(b, b.effects[PBEffects::AirCarryTurnCount], false)
        b.effects[PBEffects::AirCarryUserIndex] = -1 # If it's a battler being carried by Air Carry
        showMessage = true
      end
      if showMessage
        @battle.pbDisplay(_INTL("{1} couldn't stay airborne because of gravity!", b.pbThis))
      end
    end
  end
end

#===============================================================================
# User transforms into the target. (Transform)
#===============================================================================
class Battle::Move::TransformUserIntoTarget < Battle::Move
  def pbMoveFailed?(user, targets)
    if user.effects[PBEffects::Transform]
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    if target.effects[PBEffects::Transform] ||
       target.effects[PBEffects::Illusion]
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    user.pbTransform(target)
  end
end

#===============================================================================
# The target takes 1/8 of its total HP as damage at the end of the round (or
# double that if the target is Steel or Water type). (Salt Cure)
#===============================================================================
class Battle::Move::StartSaltCureTarget < Battle::Move
  def pbEffectAgainstTarget(user, target)
    return if !target.affectedByAdditionalEffects?
    target.effects[PBEffects::SaltCure] = true
    @battle.pbDisplay(_INTL("{1} is being salt cured!", target.pbThis))
  end
end

#===============================================================================
# Burns the target. Accuracy perfect in rain. (Sandsear Storm)
#===============================================================================
class Battle::Move::BurnTargetAlwaysHitsInRain < Battle::Move::BurnTarget
  def pbBaseAccuracy(user, target)
    return 0 if [:Rain, :HeavyRain, :Thunderstorm].include?(target.effectiveWeather) && !user.hasActiveAbility?(:MEGASOL)
    return super
  end
end

#===============================================================================
# Paralyzes the target. Accuracy perfect in rain. (Wildbolt Storm)
#===============================================================================
class Battle::Move::ParalyzeTargetAlwaysHitsInRain < Battle::Move::ParalyzeTarget
  def pbBaseAccuracy(user, target)
    return 0 if [:Rain, :HeavyRain, :Thunderstorm].include?(target.effectiveWeather) && !user.hasActiveAbility?(:MEGASOL)
    return super
  end
end

#===============================================================================
# Until the user next acts, attacks against it are certain to hit and do double
# damage. (Glaive Rush)
#===============================================================================
class Battle::Move::UserVulnerableUntilNextAction < Battle::Move
  def pbEffectAgainstTarget(user, target)
    user.effects[PBEffects::Vulnerable] = true if !target.damageState.unaffected
  end
end

#===============================================================================
# User and user's allies copy target's ability. (Doodle)
#===============================================================================
class Battle::Move::SetUserAndAlliesAbilityToTargetAbility < Battle::Move
  def ignoresSubstitute?(user); return true; end

  def pbDetermineValidTargets(user)
    @valid_targets = [user] + user.allAllies
    @valid_targets.delete_if { |battler| battler.unlosableAbility? }
  end

  def pbMoveFailed?(user, targets)
    pbDetermineValidTargets(user)
    if @valid_targets.empty?
      @battle.pbDisplay(_INTL("But it failed!"))
      return true
    end
    return false
  end

  def pbFailsAgainstTarget?(user, target, show_message)
    if !target.ability
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    @valid_targets.delete_if { |battler| battler.ability_id == target.ability_id }
    if @valid_targets.empty?
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    if target.ungainableAbility? ||
       [:HADRONENGINE, :ORICHALCUMPULSE].include?(target.ability_id)
      @battle.pbDisplay(_INTL("But it failed!")) if show_message
      return true
    end
    return false
  end

  def pbEffectAgainstTarget(user, target)
    old_abils = []
    # Change all abilities
    @valid_targets.each do |battler|
      old_abils[battler.index] = battler.ability
      @battle.pbShowAbilitySplash(battler, true, false)
      battler.ability = target.ability
      @battle.pbReplaceAbilitySplash(battler)
      @battle.pbDisplay(_INTL("{1} copied {2} {3}!",
                              battler.pbThis, target.pbOfThis(true), target.abilityName))
      @battle.pbHideAbilitySplash(battler)
    end
    # Effects after abilities were changed
    @valid_targets.each { |battler| battler.pbOnLosingAbility(old_abils[battler.index]) }
    @valid_targets.each { |battler| battler.pbTriggerAbilityOnGainingIt }
  end
end