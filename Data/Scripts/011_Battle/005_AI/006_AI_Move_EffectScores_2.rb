class Battle::AI
  #=============================================================================
  # Get a score for the given move based on its effect
  #=============================================================================
  alias aiEffectScorePart1_pbGetMoveScoreFunctionCode pbGetMoveScoreFunctionCode

  def pbGetMoveScoreFunctionCode(score, move, user, target, skill = 100)
    case move.function
    #---------------------------------------------------------------------------
    when "SleepTarget", "SleepTargetIfUserDarkrai", "SleepTargetChangeUserMeloettaForm",
         "SleepTargetAndUser"
      if target.pbCanSleep?(user, false)
        score += 30
        if skill >= PBTrainerAI.mediumSkill
          score -= 30 if target.effects[PBEffects::Yawn] > 0
        end
        if skill >= PBTrainerAI.highSkill
          score -= 30 if target.hasActiveAbility?(:MARVELSCALE)
        end
        if skill >= PBTrainerAI.bestSkill
          if target.pbHasMoveFunction?("FlinchTargetFailsIfUserNotAsleep",
                                       "UseRandomUserMoveIfAsleep")   # Snore, Sleep Talk
            score -= 50
          end
        end
      elsif skill >= PBTrainerAI.mediumSkill
        score -= 90 if move.statusMove?
      end
    #---------------------------------------------------------------------------
    when "SleepTargetNextTurn"
      if target.effects[PBEffects::Yawn] > 0 || !target.pbCanSleep?(user, false)
        score -= 90 if skill >= PBTrainerAI.mediumSkill
      else
        score += 30
        if skill >= PBTrainerAI.highSkill
          score -= 30 if target.hasActiveAbility?(:MARVELSCALE)
        end
        if skill >= PBTrainerAI.bestSkill
          if target.pbHasMoveFunction?("FlinchTargetFailsIfUserNotAsleep",
                                       "UseRandomUserMoveIfAsleep")   # Snore, Sleep Talk
            score -= 50
          end
        end
      end
    #---------------------------------------------------------------------------
    when "PoisonTarget"
      if target.pbCanPoison?(user, false)
        score += 30
        if skill >= PBTrainerAI.mediumSkill
          score += 30 if target.hp <= target.totalhp / 4
          score += 50 if target.hp <= target.totalhp / 8
          score -= 40 if target.effects[PBEffects::Yawn] > 0
          score += 30 if user.hasActiveAbility?(:POISONPUPPETEER)
        end
        if skill >= PBTrainerAI.highSkill
          score += 10 if pbRoughStat(target, :DEFENSE, skill) > 100
          score += 10 if pbRoughStat(target, :SPECIAL_DEFENSE, skill) > 100
          score -= 40 if target.hasActiveAbility?([:GUTS, :MARVELSCALE, :TOXICBOOST])
        end
      elsif skill >= PBTrainerAI.mediumSkill
        score -= 90 if move.statusMove?
      end
    #---------------------------------------------------------------------------
    when "PoisonTargetRemoveUserBindingAndEntryHazards"
      if target.pbCanPoison?(user, false)
        score += 30
        if skill >= PBTrainerAI.mediumSkill
          score += 30 if target.hp <= target.totalhp / 4
          score += 50 if target.hp <= target.totalhp / 8
          score -= 40 if target.effects[PBEffects::Yawn] > 0
          score += 30 if user.hasActiveAbility?(:POISONPUPPETEER)
        end
        if skill >= PBTrainerAI.highSkill
          score += 10 if pbRoughStat(target, :DEFENSE, skill) > 100
          score += 10 if pbRoughStat(target, :SPECIAL_DEFENSE, skill) > 100
          score -= 40 if target.hasActiveAbility?([:GUTS, :MARVELSCALE, :TOXICBOOST])
        end
      end
      score += 30 if user.effects[PBEffects::Trapping] > 0
      score += 30 if user.effects[PBEffects::LeechSeed] >= 0
      if @battle.pbAbleNonActiveCount(user.idxOwnSide) > 0
        score += 80 if user.pbOwnSide.effects[PBEffects::Spikes] > 0
        score += 80 if user.pbOwnSide.effects[PBEffects::ToxicSpikes] > 0
        score += 80 if user.pbOwnSide.effects[PBEffects::VoltSpikes] > 0
        score += 80 if user.pbOwnSide.effects[PBEffects::ChargedSpikes]
        score += 80 if user.pbOwnSide.effects[PBEffects::BubbleTrap] > 0
        score += 80 if user.pbOwnSide.effects[PBEffects::StealthRock]
        score += 80 if user.pbOwnSide.effects[PBEffects::AsteroidBelt] > 0
      end
    #---------------------------------------------------------------------------
    when "PoisonTargetLowerTargetSpeed1"
      if !target.pbCanPoison?(user, false) && !target.pbCanLowerStatStage?(:SPEED, user)
        score -= 90
      else
        if target.pbCanPoison?(user, false)
          score += 30
          if skill >= PBTrainerAI.mediumSkill
            score += 30 if target.hp <= target.totalhp / 4
            score += 50 if target.hp <= target.totalhp / 8
            score -= 40 if target.effects[PBEffects::Yawn] > 0
            score += 30 if user.hasActiveAbility?(:POISONPUPPETEER)
          end
          if skill >= PBTrainerAI.highSkill
            score += 10 if pbRoughStat(target, :DEFENSE, skill) > 100
            score += 10 if pbRoughStat(target, :SPECIAL_DEFENSE, skill) > 100
            score -= 40 if target.hasActiveAbility?([:GUTS, :MARVELSCALE, :TOXICBOOST])
          end
        end
        if target.pbCanLowerStatStage?(:SPEED, user)
          score += target.stages[:SPEED] * 10
          if skill >= PBTrainerAI.highSkill
            aspeed = pbRoughStat(user, :SPEED, skill)
            ospeed = pbRoughStat(target, :SPEED, skill)
            score += 30 if aspeed < ospeed && aspeed * 2 > ospeed
          end
        end
      end
    #---------------------------------------------------------------------------
    when "BadPoisonTarget"
      if target.pbCanPoison?(user, false)
        score += 30
        if skill >= PBTrainerAI.mediumSkill
          score += 30 if target.hp <= target.totalhp / 4
          score += 50 if target.hp <= target.totalhp / 8
          score -= 40 if target.effects[PBEffects::Yawn] > 0
          score += 30 if user.hasActiveAbility?(:POISONPUPPETEER)
        end
        if skill >= PBTrainerAI.highSkill
          score += 10 if pbRoughStat(target, :DEFENSE, skill) > 100
          score += 10 if pbRoughStat(target, :SPECIAL_DEFENSE, skill) > 100
          score -= 40 if target.hasActiveAbility?([:GUTS, :MARVELSCALE, :TOXICBOOST])
        end
      elsif skill >= PBTrainerAI.mediumSkill
        score -= 90 if move.statusMove?
      end
    #---------------------------------------------------------------------------
    when "PoisonTargetOrSleepTargetOrParalyzeTarget"
      if target.pbCanParalyze?(user, false) || target.pbCanPoison?(user, false) || target.pbCanSleep?(user, false)
        score += 30
      elsif skill >= PBTrainerAI.mediumSkill
        score -= 90 if move.statusMove?
      end
    #---------------------------------------------------------------------------
    when "PoisonTargetBoostToxicityOnConsecutiveUseAndPowerIncreasesIfTargetPoisoned"
      if target.status == :POISON || target.pbCanPoison?(user, false)
        score += 30
        if skill >= PBTrainerAI.mediumSkill
          score += 30 if target.hp <= target.totalhp / 4
          score += 50 if target.hp <= target.totalhp / 8
          score -= 40 if target.effects[PBEffects::Yawn] > 0
          score += 30 if user.hasActiveAbility?(:POISONPUPPETEER)
        end
        if skill >= PBTrainerAI.highSkill
          score += 10 if pbRoughStat(target, :DEFENSE, skill) > 100
          score += 10 if pbRoughStat(target, :SPECIAL_DEFENSE, skill) > 100
          score -= 40 if target.hasActiveAbility?([:GUTS, :MARVELSCALE, :TOXICBOOST])
        end
      elsif skill >= PBTrainerAI.mediumSkill
        score -= 90 if move.statusMove?
      end
    #---------------------------------------------------------------------------
    when "ParalyzeTarget", "ParalyzeTargetIfNotTypeImmune", "ParalyzeTargetAlwaysHitsInRain",
         "ParalyzeTargetAlwaysHitsInRainHitsTargetInSky", "ParalyzeFlinchTarget"
      if target.pbCanParalyze?(user, false) &&
         !(skill >= PBTrainerAI.mediumSkill &&
         move.id == :THUNDERWAVE &&
         Effectiveness.ineffective?(pbCalcTypeMod(move.type, user, target)))
        score += 30
        if skill >= PBTrainerAI.mediumSkill
          aspeed = pbRoughStat(user, :SPEED, skill)
          ospeed = pbRoughStat(target, :SPEED, skill)
          if aspeed < ospeed
            score += 30
          elsif aspeed > ospeed
            score -= 40
          end
        end
        if skill >= PBTrainerAI.highSkill
          score -= 40 if target.hasActiveAbility?([:GUTS, :MARVELSCALE, :QUICKFEET])
        end
      elsif skill >= PBTrainerAI.mediumSkill
        score -= 90 if move.statusMove?
      end
    #---------------------------------------------------------------------------
    when "ParalyzeTargetAndAttractOrConfuseTargetDependingOnSpecies"
      has_any_effect = false
      if target.pbCanParalyze?(user, false)
        score += 30
        if skill >= PBTrainerAI.mediumSkill
          aspeed = pbRoughStat(user, :SPEED, skill)
          ospeed = pbRoughStat(target, :SPEED, skill)
          if aspeed < ospeed
            score += 30
          elsif aspeed > ospeed
            score -= 40
          end
        end
        if skill >= PBTrainerAI.highSkill
          score -= 40 if target.hasActiveAbility?([:GUTS, :MARVELSCALE, :QUICKFEET])
        end
        has_any_effect = true
      end
      if user.isSpecies?(:PLUSLE) && user.form == 1
        if target.pbCanAttract?(user, false)
          score += 30
          has_any_effect = true
        end
      elsif user.isSpecies?(:MINUN) && user.form == 1
        if target.pbCanConfuse?(user, false)
          score += 30
          has_any_effect = true
        end
      elsif target.pbCanAttract?(user, false) || target.pbCanConfuse?(user, false)
        score += 30
        has_any_effect = true
      end
      # If none of the above can happen, no point in using this move.
      if !has_any_effect && skill >= PBTrainerAI.mediumSkill
        score -= 90
      end
    #---------------------------------------------------------------------------
    when "BurnTarget", "BurnTargetAlwaysHitsInRain"
      if target.pbCanBurn?(user, false)
        score += 30
        if skill >= PBTrainerAI.highSkill
          score -= 40 if target.hasActiveAbility?([:GUTS, :MARVELSCALE, :QUICKFEET, :FLAREBOOST])
        end
      elsif skill >= PBTrainerAI.mediumSkill
        score -= 90 if move.statusMove?
      end
    #---------------------------------------------------------------------------
    when "BurnTargetIfTargetStatsRaisedThisTurn"
      if target.pbCanBurn?(user, false)
        score += 40
        if skill >= PBTrainerAI.highSkill
          score -= 40 if target.hasActiveAbility?([:GUTS, :MARVELSCALE, :QUICKFEET, :FLAREBOOST])
        end
      else
        score -= 90
      end
    #---------------------------------------------------------------------------
    when "BurnFlinchTarget"
      if target.pbCanBurn?(user, false)
        score += 30
        if skill >= PBTrainerAI.highSkill
          score -= 40 if target.hasActiveAbility?([:GUTS, :MARVELSCALE, :QUICKFEET, :FLAREBOOST])
        end
      elsif skill >= PBTrainerAI.mediumSkill
        score -= 90 if move.statusMove?
      end
    #---------------------------------------------------------------------------
    when "BurnTargetAtEndOfNextTurn"
      score -= 90 if target.effects[PBEffects::Fireworks] || !target.pbCanBurn?(nil, false)
    #---------------------------------------------------------------------------
    when "FreezeTarget"
      if target.pbCanFreeze?(user, false)
        score += 30
        if skill >= PBTrainerAI.highSkill
          score -= 20 if target.hasActiveAbility?(:MARVELSCALE)
        end
      elsif skill >= PBTrainerAI.mediumSkill
        score -= 90 if move.statusMove?
      end
    #---------------------------------------------------------------------------
    when "FreezeTargetSuperEffectiveAgainstWater"
      if target.pbCanFreeze?(user, false)
        score += 30
        if skill >= PBTrainerAI.highSkill
          score -= 20 if target.hasActiveAbility?(:MARVELSCALE)
        end
      end
    #---------------------------------------------------------------------------
    when "FreezeTargetAlwaysHitsInHail", "FreezeFlinchTarget", "FreezeFlinchTarget30Percent"
      if target.pbCanFreeze?(user, false)
        score += 30
        if skill >= PBTrainerAI.highSkill
          score -= 20 if target.hasActiveAbility?(:MARVELSCALE)
        end
      elsif skill >= PBTrainerAI.mediumSkill
        score -= 90 if move.statusMove?
      end
    #---------------------------------------------------------------------------
    when "ParalyzeBurnOrFreezeTarget", "PoisonParalyzeOrSleepTarget", "BurnOrFreezeTarget"
      score += 30 if target.status == :NONE
    #---------------------------------------------------------------------------
    when "GiveUserStatusToTarget"
      if user.status == :NONE
        score -= 90
      else
        score += 40
      end
    #---------------------------------------------------------------------------
    when "GiveUserStatusAndStatDebuffsToTarget"
      score += 40 if user.status != :NONE ||
                     user.effects[PBEffects::Confusion] > 0 ||
                     user.effects[PBEffects::Attract] >= 0 ||
                     user.hasLoweredStatStages?
    #---------------------------------------------------------------------------
    when "GiveUserBerryEffectToTarget"
      score -= 90 if user.item.nil? || !user.item.is_berry?
    #---------------------------------------------------------------------------
    when "CureUserBurnPoisonParalysis"
      case user.status
      when :POISON
        score += 40
        if skill >= PBTrainerAI.mediumSkill
          if user.hp < user.totalhp / 8
            score += 60
          elsif skill >= PBTrainerAI.highSkill &&
                user.hp < (user.effects[PBEffects::Toxic] + 1) * user.totalhp / 16
            score += 60
          end
        end
      when :BURN, :PARALYSIS
        score += 40
      else
        score -= 90
      end
    #---------------------------------------------------------------------------
    when "CureUserPartyStatus"
      statuses = 0
      @battle.pbParty(user.index).each do |pkmn|
        statuses += 1 if pkmn && pkmn.status != :NONE
      end
      if statuses == 0
        score -= 80
      else
        score += 20 * statuses
      end
    #---------------------------------------------------------------------------
    when "ForEachMemberInUserPartyPoisonMemberIfNotPoisonTypeElseCureMemberStatusAndHealMemberByThirdOfTotalHP"
      eligible_poison_types = 0
      eligible_non_poison_types = 0
      @battle.pbParty(user.index).each do |pkmn|
        if pkmn
          eligible_poison_types += 1 if pkmn.hasType?(:POISON) && (pkmn.hp < pkmn.totalhp || pkmn.status != :NONE)
          eligible_non_poison_types += 1 if !pkmn.hasType?(:POISON) && pkmn.status == :NONE
        end
      end
      score += 20 * eligible_poison_types
      score -= 30 * eligible_non_poison_types # Poisoning your own party members may be worse than healing them
    #---------------------------------------------------------------------------
    when "LoseHalfOfTotalHPAndHealPartyMembers"
      if user.hp <= user.totalhp / 2
        score -= 90
      else
        eligible_count = 0
        @battle.pbParty(user.index).each_with_index do |pkmn, i|
          next if !pkmn
          battler = @battle.pbFindBattler(i, user)
          eligible_count += 1 if pkmn.hp < pkmn.totalhp && user.index != battler.index
        end
        if eligible_count == 0
          score -= 80
        else
          score += 20 * eligible_count
        end
      end
    #---------------------------------------------------------------------------
    when "CureTargetBurn"
      if target.opposes?(user)
        score -= 40 if target.status == :BURN
      elsif target.status == :BURN
        score += 40
      end
    #---------------------------------------------------------------------------
    when "CureTargetSleepFreezeTarget"
      if target.opposes?(user)
        score -= 40 if target.status == :SLEEP
      elsif target.status == :SLEEP
        score += 40
      end
    #---------------------------------------------------------------------------
    when "StartUserSideImmunityToInflictedStatus"
      if user.pbOwnSide.effects[PBEffects::Safeguard] > 0
        score -= 80
      elsif user.status != :NONE
        score -= 40
      else
        score += 30
      end
    #---------------------------------------------------------------------------
    when "FlinchTarget", "FlinchTargetFailsIfTargetNotUsingPriorityMove"
      score += 30
      if skill >= PBTrainerAI.highSkill
        score += 30 if !target.hasActiveAbility?(:INNERFOCUS) &&
                       target.effects[PBEffects::Substitute] == 0 &&
                       target.affectedByAdditionalEffects?
      end
    #---------------------------------------------------------------------------
    when "FlinchTargetFailsIfUserNotAsleep"
      if user.asleep?
        score += 100   # Because it can only be used while asleep
        if skill >= PBTrainerAI.highSkill
          score += 30 if !target.hasActiveAbility?(:INNERFOCUS) &&
                         target.effects[PBEffects::Substitute] == 0 &&
                         target.affectedByAdditionalEffects?
        end
      else
        score -= 90   # Because it will fail here
        score = 0 if skill >= PBTrainerAI.bestSkill
      end
    #---------------------------------------------------------------------------
    when "FlinchTargetFailsIfNotUserFirstTurn"
      if user.turnCount == 0
        if skill >= PBTrainerAI.highSkill
          score += 30 if !target.hasActiveAbility?(:INNERFOCUS) &&
                         target.effects[PBEffects::Substitute] == 0 &&
                         target.affectedByAdditionalEffects?
        end
      else
        score -= 90   # Because it will fail here
        score = 0 if skill >= PBTrainerAI.bestSkill
      end
    #---------------------------------------------------------------------------
    when "FlinchTargetDoublePowerIfTargetInSky"
      if skill >= PBTrainerAI.highSkill
        score += 30 if !target.hasActiveAbility?(:INNERFOCUS) &&
                       target.effects[PBEffects::Substitute] == 0 &&
                       target.affectedByAdditionalEffects?
      end
    #---------------------------------------------------------------------------
    when "FlinchTargetIfTargetSpAtkLessThan70"
      if skill >= PBTrainerAI.highSkill
        score += 30 if target.spatk < 70
      end
    #---------------------------------------------------------------------------
    when "ConfuseTarget", "ConfuseTargetAlwaysHitsInRainHitsTargetInSky", "ConfuseFlinchTarget",
         "ConfuseTargetIfTargetStatsRaisedThisTurn", "ConfuseTargetCrashDamageIfFails"
      if target.pbCanConfuse?(user, false)
        score += 30
      elsif skill >= PBTrainerAI.mediumSkill
        score -= 90 if move.statusMove?
      end
    #---------------------------------------------------------------------------
    when "ConfusePoisonTarget"
      if target.pbCanConfuse?(user, false) || target.pbCanPoison?(user, false)
        if target.pbCanConfuse?(user, false)
          score += 30
        end
        if target.pbCanPoison?(user, false)
          score += 30
          if skill >= PBTrainerAI.mediumSkill
            score += 30 if target.hp <= target.totalhp / 4
            score += 50 if target.hp <= target.totalhp / 8
            score -= 40 if target.effects[PBEffects::Yawn] > 0
            score += 30 if user.hasActiveAbility?(:POISONPUPPETEER)
          end
          if skill >= PBTrainerAI.highSkill
            score += 10 if pbRoughStat(target, :DEFENSE, skill) > 100
            score += 10 if pbRoughStat(target, :SPECIAL_DEFENSE, skill) > 100
            score -= 40 if target.hasActiveAbility?([:GUTS, :MARVELSCALE, :TOXICBOOST])
          end
        end
      elsif skill >= PBTrainerAI.mediumSkill
        score -= 90 if move.statusMove?
      end
    #---------------------------------------------------------------------------
    when "ConfuseTargetAndPossiblyUser", "ConfuseTargetAndUser"
      if target.pbCanConfuse?(user, false)
        score += 30
        if !user.pbCanConfuseSelf?(false)
          score += 30
        end
      elsif skill >= PBTrainerAI.mediumSkill
        score -= 90 if move.statusMove?
      end
    #---------------------------------------------------------------------------      
    when "ConfuseTargetAlwaysInRain"
      if target.pbCanConfuse?(user, false)
        score += 30
        if [:Rain, :HeavyRain, :Thunderstorm].include?(user.effectiveWeather) && !user.hasActiveAbility?(:MEGASOL)
          score += 30
        end
      elsif skill >= PBTrainerAI.mediumSkill
        score -= 90 if move.statusMove?
      end
    #---------------------------------------------------------------------------
    when "ConfuseTargetOrPoisonTarget"
      if target.pbCanConfuse?(user, false) || target.pbCanPoison?(user, false)
        score += 30
      elsif skill >= PBTrainerAI.mediumSkill
        score -= 90 if move.statusMove?
      end
    #---------------------------------------------------------------------------
    when "ConfuseUser"
      # Who in their right mind would use this move?
      score -= 90 if move.statusMove?
    #---------------------------------------------------------------------------
    when "ConfuseUserAtStart"
      score -= 20 if user.effects[PBEffects::Confusion] == 0
    #---------------------------------------------------------------------------
    when "AttractTarget"
      canattract = true
      agender = user.gender
      ogender = target.gender
      if agender == 2 || ogender == 2 || agender == ogender
        score -= 90
        canattract = false
      elsif target.effects[PBEffects::Attract] >= 0
        score -= 80
        canattract = false
      elsif skill >= PBTrainerAI.bestSkill && target.hasActiveAbility?(:OBLIVIOUS)
        score -= 80
        canattract = false
      end
      if skill >= PBTrainerAI.highSkill
        if canattract && target.hasActiveItem?(:DESTINYKNOT) &&
           user.pbCanAttract?(target, false)
          score -= 30
        end
      end
    #---------------------------------------------------------------------------
    when "InflictRandomStatusOnTarget"
      score -= 90 if move.statusMove? &&
                     !target.pbCanBurn?(user, false) &&
                     !target.pbCanParalyze?(user, false) &&
                     !target.pbCanPoison?(user, false) &&
                     !target.pbCanSleep?(user, false) &&
                     !target.pbCanFreeze?(user, false) &&
                     !target.pbCanConfuse?(user, false) &&
                     !target.pbCanAttract?(user, false)
    #---------------------------------------------------------------------------
    when "InflictRandomStatusOnTargetExceptFreeze"
      score -= 90 if move.statusMove? &&
                     !target.pbCanBurn?(user, false) &&
                     !target.pbCanParalyze?(user, false) &&
                     !target.pbCanPoison?(user, false) &&
                     !target.pbCanSleep?(user, false) &&
                     !target.pbCanConfuse?(user, false) &&
                     !target.pbCanAttract?(user, false)
    #---------------------------------------------------------------------------
    when "SetUserTypesBasedOnEnvironment"
      if !user.canChangeType?
        score -= 90
      elsif skill >= PBTrainerAI.mediumSkill
        new_type = nil
        case @battle.field.terrain
        when :Electric
          new_type = :ELECTRIC if GameData::Type.exists?(:ELECTRIC)
        when :Grassy
          new_type = :GRASS if GameData::Type.exists?(:GRASS)
        when :Misty
          new_type = :FAIRY if GameData::Type.exists?(:FAIRY)
        when :Psychic
          new_type = :PSYCHIC if GameData::Type.exists?(:PSYCHIC)
        when :Lava
          new_type = :FIRE
        when :Crystal
          new_type = :CRYSTAL
        when :Icy
          new_type = :ICE
        when :Sticky
          new_type = :POISON
        end
        if !new_type
          envtypes = {
            :None        => :NORMAL,
            :Grass       => :GRASS,
            :TallGrass   => :GRASS,
            :MovingWater => :WATER,
            :StillWater  => :WATER,
            :Puddle      => :WATER,
            :Underwater  => :WATER,
            :Cave        => :ROCK,
            :Rock        => :GROUND,
            :Sand        => :GROUND,
            :Forest      => :BUG,
            :ForestGrass => :BUG,
            :Snow        => :ICE,
            :Ice         => :ICE,
            :Volcano     => :FIRE,
            :Graveyard   => :GHOST,
            :Sky         => :FLYING,
            :Space       => :DRAGON,
            :UltraSpace  => :PSYCHIC
          }
          new_type = envtypes[@battle.environment]
          new_type = nil if !GameData::Type.exists?(new_type)
          new_type ||= :NORMAL
        end
        score -= 90 if !user.pbHasOtherType?(new_type)
      end
    #---------------------------------------------------------------------------
    when "SetUserTypesToResistLastAttack"
      if !user.canChangeType?
        score -= 90
      elsif !target.lastMoveUsed || !target.lastMoveUsedType ||
            GameData::Type.get(target.lastMoveUsedType).pseudo_type
        score -= 90
      else
        aType = nil
        target.eachMove do |m|
          next if m.id != target.lastMoveUsed
          aType = m.pbCalcType(user)
          break
        end
        if aType
          has_possible_type = false
          GameData::Type.each do |t|
            next if t.pseudo_type || user.pbHasType?(t.id) ||
                    !Effectiveness.resistant_type?(target.lastMoveUsedType, t.id)
            has_possible_type = true
            break
          end
          score -= 90 if !has_possible_type
        else
          score -= 90
        end
      end
    #---------------------------------------------------------------------------
    when "SetUserTypesToTargetTypes"
      if !user.canChangeType? || target.pbTypes(true).length == 0
        score -= 90
      elsif user.pbTypes == target.pbTypes &&
            user.effects[PBEffects::Type3] == target.effects[PBEffects::Type3]
        score -= 90
      end
    #---------------------------------------------------------------------------
    when "UserTargetSwapTypes"
      if !user.canChangeType? || !target.canChangeType? || target.pbTypes(true).length == 0
        score -= 90
      elsif user.pbTypes == target.pbTypes &&
            user.effects[PBEffects::Type3] == target.effects[PBEffects::Type3]
        score -= 90
      end
    #---------------------------------------------------------------------------
    when "SetUserTypesToUserMoveType"
      if user.canChangeType?
        has_possible_type = false
        user.eachMoveWithIndex do |m, i|
          break if Settings::MECHANICS_GENERATION >= 6 && i > 0
          next if GameData::Type.get(m.type).pseudo_type
          next if user.pbHasType?(m.type)
          has_possible_type = true
          break
        end
        score -= 90 if !has_possible_type
      else
        score -= 90
      end
    #---------------------------------------------------------------------------
    when "SetTargetTypesToPsychic"
      if target.pbHasOtherType?(:PSYCHIC)
        score -= 90
      elsif !target.canChangeType?
        score -= 90
      end
    #---------------------------------------------------------------------------
    when "SetTargetTypesToWater"
      if target.effects[PBEffects::Substitute] > 0 || !target.canChangeType?
        score -= 90
      elsif !target.pbHasOtherType?(:WATER)
        score -= 90
      end
    #---------------------------------------------------------------------------
    when "AddGhostTypeToTarget"
      score -= 90 if target.pbHasType?(:GHOST)
    #---------------------------------------------------------------------------
    when "AddGrassTypeToTarget"
      score -= 90 if target.pbHasType?(:GRASS)
    #---------------------------------------------------------------------------
    when "AddSteelTypeToUser"
      score -= 90 if user.pbHasType?(:STEEL) || !user.canChangeType?
    #---------------------------------------------------------------------------
    when "UserLosesFireType"
      score -= 90 if !user.pbHasType?(:FIRE)
    #---------------------------------------------------------------------------
    when "UserLosesElectricType"
      score -= 90 if !user.pbHasType?(:ELECTRIC)
    #---------------------------------------------------------------------------
    when "ReplaceTargetSecondTypeWithCrystalTypeAndConfuseTargetAndLowerTargetHP30Percent"
      score -= 45 if !target.canChangeType? || target.pbHasType?(:CRYSTAL)
      score -= 45 if !target.pbCanConfuse?(user, false)
    #---------------------------------------------------------------------------
    when "SetTargetAbilityToSimple"
      if target.effects[PBEffects::Substitute] > 0
        score -= 90
      elsif skill >= PBTrainerAI.mediumSkill
        if target.unstoppableAbility? || [:TRUANT, :SIMPLE].include?(target.ability)
          score -= 90
        end
      end
    #---------------------------------------------------------------------------
    when "SetTargetAbilityToInsomnia"
      if target.effects[PBEffects::Substitute] > 0
        score -= 90
      elsif skill >= PBTrainerAI.mediumSkill
        if target.unstoppableAbility? || [:TRUANT, :INSOMNIA].include?(target.ability_id)
          score -= 90
        end
      end
    #---------------------------------------------------------------------------
    when "SetUserAbilityToTargetAbility"
      score -= 40   # don't prefer this move
      if skill >= PBTrainerAI.mediumSkill
        if !target.ability || user.ability == target.ability ||
           user.unlosableAbility? ||
           [:FLOWERGIFT, :FORECAST, :ILLUSION, :IMPOSTER, :MULTITYPE, :RKSSYSTEM,
            :TRACE, :WONDERGUARD, :ZENMODE].include?(target.ability_id)
          score -= 90
        end
      end
      if skill >= PBTrainerAI.highSkill
        if target.ability == :TRUANT && user.opposes?(target)
          score -= 90
        elsif target.ability == :SLOWSTART && user.opposes?(target)
          score -= 90
        end
      end
    #---------------------------------------------------------------------------
    when "SetUserAndAlliesAbilityToTargetAbility"
      score -= 40   # don't prefer this move
      if skill >= PBTrainerAI.mediumSkill
        if !target.ability || (user.ability == target.ability && user.allAllies.all? { |b| b.ability == target.ability }) ||
           (user.unlosableAbility? && user.allAllies.all? { |b| b.unlosableAbility? }) ||
           [:FLOWERGIFT, :FORECAST, :ILLUSION, :IMPOSTER, :MULTITYPE, :RKSSYSTEM,
            :TRACE, :WONDERGUARD, :ZENMODE].include?(target.ability_id)
          score -= 90
        end
      end
      if skill >= PBTrainerAI.highSkill
        if target.ability == :TRUANT && user.opposes?(target)
          score -= 90
        elsif target.ability == :SLOWSTART && user.opposes?(target)
          score -= 90
        end
      end
    #---------------------------------------------------------------------------
    when "SetTargetAbilityToUserAbility"
      score -= 40   # don't prefer this move
      if target.effects[PBEffects::Substitute] > 0
        score -= 90
      elsif skill >= PBTrainerAI.mediumSkill
        if !user.ability || user.ability == target.ability ||
           [:MULTITYPE, :RKSSYSTEM, :TRUANT].include?(target.ability_id) ||
           [:FLOWERGIFT, :FORECAST, :ILLUSION, :IMPOSTER, :MULTITYPE, :RKSSYSTEM,
            :TRACE, :ZENMODE].include?(user.ability_id)
          score -= 90
        end
        if skill >= PBTrainerAI.highSkill
          if user.ability == :TRUANT && user.opposes?(target)
            score += 90
          elsif user.ability == :SLOWSTART && user.opposes?(target)
            score += 90
          end
        end
      end
    #---------------------------------------------------------------------------
    when "UserTargetSwapAbilities"
      score -= 40   # don't prefer this move
      if skill >= PBTrainerAI.mediumSkill
        if (!user.ability && !target.ability) ||
           user.ability == target.ability ||
           user.unlosableAbility? ||
           user.ungainableAbility?
          score -= 90
        end
      end
      if skill >= PBTrainerAI.highSkill
        if target.ability == :TRUANT && user.opposes?(target)
          score -= 90
        elsif target.ability == :SLOWSTART && user.opposes?(target)
          score -= 90
        end
      end
    #---------------------------------------------------------------------------
    when "NegateTargetAbility"
      if target.effects[PBEffects::Substitute] > 0 ||
         target.effects[PBEffects::GastroAcid]
        score -= 90
      elsif skill >= PBTrainerAI.highSkill
        score -= 90 if [:MULTITYPE, :RKSSYSTEM, :SLOWSTART, :TRUANT].include?(target.ability_id)
      end
    #---------------------------------------------------------------------------
    when "NegateTargetAbilityIfTargetActed"
      if skill >= PBTrainerAI.mediumSkill
        userSpeed   = pbRoughStat(user, :SPEED, skill)
        targetSpeed = pbRoughStat(target, :SPEED, skill)
        if userSpeed < targetSpeed
          score += 30
        end
      else
        score += 30
      end
    #---------------------------------------------------------------------------
    when "NegateTargetAbilityForThreeTurns"
      if target.effects[PBEffects::Stare] > 0 || (skill >= PBTrainerAI.highSkill && target.unstoppableAbility?)
        score -= 90
      end
    #---------------------------------------------------------------------------
    when "IgnoreTargetAbility"
    #---------------------------------------------------------------------------
    when "UserVulnerableUntilNextAction"
    #---------------------------------------------------------------------------
    when "StartUserAirborne"
      if user.effects[PBEffects::MagnetRise] > 0 ||
         user.effects[PBEffects::Ingrain] ||
         user.effects[PBEffects::SmackDown]
        score -= 90
      end
    #---------------------------------------------------------------------------
    when "StartUserAndAlliesAirborneBasedOnWeight"
      score -= 90 if user.effects[PBEffects::AirCarryUserIndex] >= 0
    #---------------------------------------------------------------------------
    when "StartUserBypassImmunityAndAccuracy"
      if user.effects[PBEffects::SignalBoostMoveActive]
        score -= 90
      end
    #---------------------------------------------------------------------------
    when "StartUserNeverMissesUnlessHitThisTurn"
      score -= 90 if user.effects[PBEffects::DropGuardAccuracy]
    #---------------------------------------------------------------------------
    when "StartTargetAirborneAndAlwaysHitByMoves"
      if target.effects[PBEffects::Telekinesis] > 0 ||
         target.effects[PBEffects::Ingrain] ||
         target.effects[PBEffects::SmackDown]
        score -= 90
      end
    #---------------------------------------------------------------------------
    when "StartTargetRingingRing"
      score += 10 if !target.effects[PBEffects::RingingRing]
    #---------------------------------------------------------------------------
    when "StartTargetShowerEffect"
      score -= 90 if target.effects[PBEffects::ShowerTurnCount] > 0
    #---------------------------------------------------------------------------
    when "StartUserColdSteel"
      score -= 90 if user.effects[PBEffects::ColdSteelTurnCount] > 0
    #---------------------------------------------------------------------------
    when "StartUserRaiseAtkSpAtk2WhenScoresKO"
      score -= 90 if user.effects[PBEffects::DragonsPrideTurnCount] > 0
    #---------------------------------------------------------------------------
    when "HitsTargetInSky"
    #---------------------------------------------------------------------------
    when "HitsTargetInSkyGroundsTarget", "HitsTargetInSkyGroundsTargetSuperEffectiveAgainstAirborneTarget"
      if skill >= PBTrainerAI.mediumSkill
        score += 20 if target.effects[PBEffects::MagnetRise] > 0
        score += 20 if target.effects[PBEffects::Telekinesis] > 0
        score += 20 if target.effects[PBEffects::AirCarryUserIndex] >= 0
        score += 20 if target.effects[PBEffects::AirSupportTurnCount] > 0
        score += 20 if target.inTwoTurnAttack?("TwoTurnAttackInvulnerableInSky",
                                               "TwoTurnAttackInvulnerableInSkyParalyzeTarget")
        score += 20 if target.pbHasType?(:FLYING)
        score += 20 if target.hasAirborneAbility?
        score += 20 if target.hasActiveItem?(:AIRBALLOON)
      end
    #---------------------------------------------------------------------------
    when "StartGravity"
      if @battle.field.effects[PBEffects::Gravity] > 0
        score -= 90
      elsif skill >= PBTrainerAI.mediumSkill
        score -= 30
        score -= 20 if user.effects[PBEffects::SkyDrop] >= 0
        score -= 20 if user.effects[PBEffects::MagnetRise] > 0
        score -= 20 if user.effects[PBEffects::Telekinesis] > 0
        score -= 20 if user.effects[PBEffects::AirCarryUserIndex] >= 0
        score -= 20 if user.effects[PBEffects::AirSupportTurnCount] > 0
        score -= 20 if user.pbHasType?(:FLYING)
        score -= 20 if user.hasAirborneAbility?
        score -= 20 if user.hasActiveItem?(:AIRBALLOON)
        score += 20 if target.effects[PBEffects::SkyDrop] >= 0
        score += 20 if target.effects[PBEffects::MagnetRise] > 0
        score += 20 if target.effects[PBEffects::Telekinesis] > 0
        score += 20 if target.effects[PBEffects::AirCarryUserIndex] >= 0
        score += 20 if target.effects[PBEffects::AirSupportTurnCount] > 0
        score += 20 if target.inTwoTurnAttack?("TwoTurnAttackInvulnerableInSky",
                                               "TwoTurnAttackInvulnerableInSkyParalyzeTarget",
                                               "TwoTurnAttackInvulnerableInSkyTargetCannotAct")
        score += 20 if target.pbHasType?(:FLYING)
        score += 20 if target.hasAirborneAbility?
        score += 20 if target.hasActiveItem?(:AIRBALLOON)
      end
    #---------------------------------------------------------------------------
    when "StartSaltCureTarget"
      score -= 90 if !target.affectedByAdditionalEffects?
    #---------------------------------------------------------------------------
    when "TransformUserIntoTarget"
      score -= 70
    #---------------------------------------------------------------------------
    else
      return aiEffectScorePart1_pbGetMoveScoreFunctionCode(score, move, user, target, skill)
    end
    return score
  end
end
