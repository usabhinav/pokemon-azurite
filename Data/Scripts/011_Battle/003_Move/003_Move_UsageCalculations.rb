class Battle::Move
  #=============================================================================
  # Move's type calculation
  #=============================================================================
  def pbBaseType(user)
    ret = @type
    if ret && user.abilityActive?
      ret = Battle::AbilityEffects.triggerModifyMoveBaseType(user.ability, user, self, ret)
    end
    return ret
  end

  def pbCalcType(user, mystery_shroud_type = nil)
    @powerBoost = false
    ret = pbBaseType(user)
    if ret && GameData::Type.exists?(:ELECTRIC)
      if @battle.field.effects[PBEffects::IonDeluge] && ret == :NORMAL
        ret = :ELECTRIC
        @powerBoost = false
      end
      if user.effects[PBEffects::Electrify]
        ret = :ELECTRIC
        @powerBoost = false
      end
    end
    if ret && @battle.field.effects[PBEffects::MysteryShroud] > 0 && !mystery_shroud_type.nil?
      ret = mystery_shroud_type
      @powerBoost = false
    end
    return ret
  end

  #=============================================================================
  # Type effectiveness calculation
  #=============================================================================
  def pbCalcTypeModSingle(moveType, defType, user, target)
    ret = Effectiveness.calculate_one(moveType, defType)
    # Crystal Adaptation (MUST go be FIRST in list of type modifier effects in this function)
    # Allows all other abilities/items/moves to override this effect
    if target.hasActiveAbility?(:CRYSTALADAPTATION) && target.effects[PBEffects::TypeModsI]
      ret = target.effects[PBEffects::TypeModsI]
    end
    # Crystal Surge (MUST be SECOND in list of type modifier effects in this function)
    if @battle.pbCheckGlobalAbility(:CRYSTALSURGE)
      ret = Effectiveness::NORMAL_EFFECTIVE_ONE
    end
    if Effectiveness.ineffective_type?(moveType, defType)
      # Ring Target
      if target.hasActiveItem?(:RINGTARGET)
        ret = Effectiveness::NORMAL_EFFECTIVE_ONE
      end
      # Foresight
      if (user.hasActiveAbility?(:SCRAPPY) || user.hasActiveAbility?(:MINDSEYE) ||
          target.effects[PBEffects::Foresight]) && defType == :GHOST
        ret = Effectiveness::NORMAL_EFFECTIVE_ONE
      end
      # Miracle Eye
      if target.effects[PBEffects::MiracleEye] && defType == :DARK
        ret = Effectiveness::NORMAL_EFFECTIVE_ONE
      end
    elsif Effectiveness.super_effective_type?(moveType, defType)
      # Delta Stream's weather
      if target.effectiveWeather == :StrongWinds && defType == :FLYING
        ret = Effectiveness::NORMAL_EFFECTIVE_ONE
      end
    end
    # Grounded Flying-type Pokémon become susceptible to Ground moves
    if !target.airborne? && defType == :FLYING && moveType == :GROUND
      ret = Effectiveness::NORMAL_EFFECTIVE_ONE
    end
    # Entersphere
    if user.hasActiveAbility?(:ENTERSPHERE) && pbContactMove?(user) && moveType != :FIRE
      ret *= Effectiveness.calculate_one(:FIRE, defType).to_f / Effectiveness::NORMAL_EFFECTIVE_ONE
    end
    # Crystal Hammer
    if user.hasActiveItem?(:CRYSTALHAMMER)
      ret = Effectiveness::SUPER_EFFECTIVE_ONE if defType == :CRYSTAL
    end
    # Joyful Globe
    if user.hasActiveItem?(:JOYFULGLOBE) && user.pbHasType?(:NORMAL) && moveType == :NORMAL 
      ret = Effectiveness::SUPER_EFFECTIVE_ONE if defType == :FIGHTING
    end
    # Fire Red Medal (fire moves are at least neutral effective against target if the user has fire typing)
    if user.hasActiveItem?(:FIREREDMEDAL) && user.pbHasType?(:FIRE) && moveType == :FIRE
      ret = [ret, Effectiveness::NORMAL_EFFECTIVE_ONE].max
    end
    # Leaf Green Medal (grass moves are at least neutral effective against target if the user has grass typing)
    if user.hasActiveItem?(:LEAFGREENMEDAL) && user.pbHasType?(:GRASS) && moveType == :GRASS
      ret = [ret, Effectiveness::NORMAL_EFFECTIVE_ONE].max
    end
    # Aqua Blue Medal (water moves are at least neutral effective against target if the user has water typing)
    if user.hasActiveItem?(:AQUABLUEMEDAL) && user.pbHasType?(:WATER) && moveType == :WATER
      ret = [ret, Effectiveness::NORMAL_EFFECTIVE_ONE].max
    end
    # Volt Yellow Medal (water moves are at least neutral effective against target if the user has water typing)
    if user.hasActiveItem?(:VOLTYELLOWMEDAL) && user.pbHasType?(:ELECTRIC) && moveType == :ELECTRIC
      ret = [ret, Effectiveness::NORMAL_EFFECTIVE_ONE].max
    end
    # Crystal Torrent (water moves are at least neutral effective against target)
    if user.hasActiveAbility?(:CRYSTALTORRENT) && moveType == :WATER
      ret = [ret, Effectiveness::NORMAL_EFFECTIVE_ONE].max
    end
    # Crystal Blaze (fire moves are at least neutral effective against target)
    if user.hasActiveAbility?(:CRYSTALBLAZE) && moveType == :FIRE
      ret = [ret, Effectiveness::NORMAL_EFFECTIVE_ONE].max
    end
    # Crystal Overgrow (grass moves are at least neutral effective against target)
    if user.hasActiveAbility?(:CRYSTALOVERGROW) && moveType == :GRASS
      ret = [ret, Effectiveness::NORMAL_EFFECTIVE_ONE].max
    end
    # Crystal Aura (aura/pulse moves are at least neutral effective against target)
    if user.hasActiveAbility?(:CRYSTALAURA) && pulseMove?
      ret = [ret, Effectiveness::NORMAL_EFFECTIVE_ONE].max
    end
    # Deceptive (moves are at most neutral effective except fire/water/grass)
    if target.hasActiveAbility?(:DECEPTIVE)
      if ![:FIRE, :WATER, :GRASS].include?(moveType)
        ret = [ret, Effectiveness::NORMAL_EFFECTIVE_ONE].min
      end
    end
    # Subtraction (target loses certain weaknesses, or all weaknesses if one of its allies has Addition)
    subtractionCount = 0
    @battle.allSameSideBattlers(target.index).each do |b|
      subtractionCount += 1 if b.hasActiveAbility?(:SUBTRACTION)
    end
    if subtractionCount > 0
      if @battle.pbCheckAllyAbility(:ADDITION, target.index) || target.effects[PBEffects::SubtractionTypes][0...subtractionCount].include?(moveType)
        ret = [ret, Effectiveness::NORMAL_EFFECTIVE_ONE].min
      end
    end
    # Bizarre Band (all resistances become weaknesses)
    if !@battle.pbCheckGlobalBizarreBand.nil? && ret == Effectiveness::NOT_VERY_EFFECTIVE_ONE
      ret = Effectiveness::SUPER_EFFECTIVE_ONE
    end
    # Crystal Energy
    if user.hasActiveAbility?(:CRYSTALENERGY) && target.pbHasType?(:CRYSTAL)
      ret = Effectiveness::SUPER_EFFECTIVE_ONE
    end
    # Inverse Room (type resistances are inverted)
    if @battle.field.effects[PBEffects::InverseRoom] > 0 && @battle.pbCheckAllyCosmoCube(target.index).nil?
      if ret == Effectiveness::SUPER_EFFECTIVE_ONE
        ret = Effectiveness::NOT_VERY_EFFECTIVE_ONE
      elsif ret == Effectiveness::NOT_VERY_EFFECTIVE_ONE || ret == Effectiveness::INEFFECTIVE
        ret = Effectiveness::SUPER_EFFECTIVE_ONE
      end
    end
    return ret
  end

  def pbCalcTypeMod(moveType, user, target)
    return Effectiveness::NORMAL_EFFECTIVE if !moveType
    return Effectiveness::NORMAL_EFFECTIVE if moveType == :GROUND &&
                                              target.pbHasType?(:FLYING) &&
                                              target.hasActiveItem?(:IRONBALL)
    # Determine types
    tTypes = target.pbTypes(true)
    # Get effectivenesses
    typeMods = [Effectiveness::NORMAL_EFFECTIVE_ONE] * 3   # 3 types max
    # Crystal Adaptation
    # Values are used in pbCalcTypeModSingle
    res = target.effects[PBEffects::CrystalAdaptation]
    if target.hasActiveAbility?(:CRYSTALADAPTATION) && res[moveType]
      if res[moveType] < Effectiveness::NORMAL_EFFECTIVE
        typeMods[0] = Effectiveness::NOT_VERY_EFFECTIVE_ONE
      end
      if res[moveType] < Effectiveness::NORMAL_EFFECTIVE/2
        typeMods[1] = Effectiveness::NOT_VERY_EFFECTIVE_ONE
      end
    end
    if moveType == :SHADOW
      if target.shadowPokemon?
        typeMods[0] = Effectiveness::NOT_VERY_EFFECTIVE_ONE
      else
        typeMods[0] = Effectiveness::SUPER_EFFECTIVE_ONE
      end
    else
      tTypes.each_with_index do |type, i|
        target.effects[PBEffects::TypeModsI] = typeMods[i]
        typeMods[i] = pbCalcTypeModSingle(moveType, type, user, target)
        target.effects[PBEffects::TypeModsI] = nil
      end
    end
    # Multiply all effectivenesses together
    ret = 1
    typeMods.each { |m| ret *= m }
    # Unholy
    if target.hasActiveAbility?(:UNHOLY) && [:LIGHT, :GHOST, :FAIRY].include?(moveType)
      ret /= Effectiveness::NORMAL_EFFECTIVE_ONE
    end
    # Spice Tank
    if target.hasActiveAbility?(:SPICETANK) && [:FIRE, :ICE].include?(moveType)
      ret /= Effectiveness::NORMAL_EFFECTIVE_ONE
    end
    # Flytrap
    if target.hasActiveAbility?(:FLYTRAP) && moveType == :BUG
      ret /= Effectiveness::NORMAL_EFFECTIVE_ONE
    end
    # Deceptive (fire/water/grass moves are super-effective)
    # Placed here and not in pbCalcTypeModSingle because multi-typed Pokemon shouldn't get stacked
    # weakness type mods. If it did, then a dual-type Pokemon would receive 4x damage instead of
    # only 2x.
    if target.hasActiveAbility?(:DECEPTIVE) && [:FIRE, :WATER, :GRASS].include?(moveType)
      ret = Effectiveness::NORMAL_EFFECTIVE * Effectiveness::NORMAL_EFFECTIVE_ONE
    end
    # Tar Shot
    ret *= 2 if target.effects[PBEffects::TarShot] && moveType == :FIRE
    # Bright Contrast
    if @battle.field.effects[PBEffects::BrightContrast] > 0
      if Effectiveness.not_very_effective?(ret)
        ret /= 2
      elsif Effectiveness.super_effective?(ret)
        ret *= 2
      end
    end
    # Air Lense
    if @battle.field.effects[PBEffects::AirLense] > 0
      ret = Effectiveness::INEFFECTIVE
    end
    return Effectiveness::NORMAL_EFFECTIVE if moveType == :ELECTRIC &&
          user.hasActiveAbility?(:CRYSTALLINE) && ret == Effectiveness::INEFFECTIVE
    return Effectiveness::NORMAL_EFFECTIVE if moveType == :PSYCHIC &&
          user.hasActiveAbility?(:DARKLIGHT) && ret == Effectiveness::INEFFECTIVE && target.pbHasType?(:DARK)
    return ret
  end

  #=============================================================================
  # Accuracy check
  #=============================================================================
  def pbBaseAccuracy(user, target); return @accuracy; end

  # Accuracy calculations for one-hit KO moves are handled elsewhere.
  def pbAccuracyCheck(user, target)
    # "Always hit" effects and "always hit" accuracy
    return true if target.effects[PBEffects::Telekinesis] > 0
    return true if target.effects[PBEffects::Minimize] && tramplesMinimize? && Settings::MECHANICS_GENERATION >= 6
    return true if user.effects[PBEffects::SignalBoostMoveActive]
    return true if user.effects[PBEffects::DropGuardAccuracy]
    baseAcc = pbBaseAccuracy(user, target)
    return true if baseAcc == 0
    # Calculate all multiplier effects
    modifiers = {}
    modifiers[:base_accuracy]  = baseAcc
    modifiers[:accuracy_stage] = user.modifiedStages[:ACCURACY]
    modifiers[:evasion_stage]  = target.modifiedStages[:EVASION]
    modifiers[:accuracy_multiplier] = 1.0
    modifiers[:evasion_multiplier]  = 1.0
    pbCalcAccuracyModifiers(user, target, modifiers)
    # Check if move can't miss
    return true if modifiers[:base_accuracy] == 0
    # Calculation
    accStage = [[modifiers[:accuracy_stage], -6].max, 7].min + 6
    evaStage = [[modifiers[:evasion_stage], -6].max, 7].min + 6
    stageMul = [3, 3, 3, 3, 3, 3, 3, 4, 5, 6, 7, 8, 9, 10]
    stageDiv = [9, 8, 7, 6, 5, 4, 3, 3, 3, 3, 3, 3, 3, 3]
    accuracy = 100.0 * stageMul[accStage] / stageDiv[accStage]
    evasion  = 100.0 * stageMul[evaStage] / stageDiv[evaStage]
    accuracy = (accuracy * modifiers[:accuracy_multiplier]).round
    evasion  = (evasion  * modifiers[:evasion_multiplier]).round
    evasion = 1 if evasion < 1
    threshold = modifiers[:base_accuracy] * accuracy / evasion
    # Calculation
    r = @battle.pbRandom(100)
    if Settings::AFFECTION_EFFECTS && @battle.internalBattle &&
       target.pbOwnedByPlayer? && target.affection_level == 5 && !target.mega? && !target.megaEqualizer?
      return true if r < threshold - 10
      target.damageState.affection_missed = true if r < threshold
      return false
    end
    return r < threshold
  end

  def pbCalcAccuracyModifiers(user, target, modifiers)
    # Ability effects that alter accuracy calculation
    if user.abilityActive?
      Battle::AbilityEffects.triggerAccuracyCalcFromUser(
        user.ability, modifiers, user, target, self, @calcType
      )
    end
    user.allAllies.each do |b|
      next if !b.abilityActive?
      Battle::AbilityEffects.triggerAccuracyCalcFromAlly(
        b.ability, modifiers, user, target, self, @calcType
      )
    end
    if target.abilityActive? && !target.beingMoldBroken?
      Battle::AbilityEffects.triggerAccuracyCalcFromTarget(
        target.ability, modifiers, user, target, self, @calcType
      )
    end
    # Item effects that alter accuracy calculation
    if user.itemActive?
      Battle::ItemEffects.triggerAccuracyCalcFromUser(
        user.item, modifiers, user, target, self, @calcType
      )
    end
    if target.itemActive?
      Battle::ItemEffects.triggerAccuracyCalcFromTarget(
        target.item, modifiers, user, target, self, @calcType
      )
    end
    # Other effects, inc. ones that set accuracy_multiplier or evasion_stage to
    # specific values
    if @battle.field.effects[PBEffects::Gravity] > 0
      modifiers[:accuracy_multiplier] *= 5 / 3.0
    end
    if user.effects[PBEffects::MicleBerry]
      user.effects[PBEffects::MicleBerry] = false
      modifiers[:accuracy_multiplier] *= 1.2
    end
    if user.effectiveWeather == :Thunderstorm && !user.hasActiveAbility?(:MEGASOL) && @calcType == :ELECTRIC
      modifiers[:accuracy_multiplier] *= 1.1
    end
    if @battle.field.effects[PBEffects::Darkened] && ![:DARK, :LIGHT, :FIRE, :COSMIC, :ELECTRIC].include?(@calcType)
      modifiers[:accuracy_multiplier] *= 0.8
    end
    if @battle.field.effects[PBEffects::Perform] > 0 && @calcType == :SOUND
      modifiers[:accuracy_multiplier] *= 1.5
    end
    modifiers[:evasion_stage] = 0 if target.effects[PBEffects::Foresight] && modifiers[:evasion_stage] > 0
    modifiers[:evasion_stage] = 0 if target.effects[PBEffects::MiracleEye] && modifiers[:evasion_stage] > 0
  end

  #=============================================================================
  # Critical hit check
  #=============================================================================
  # Return values:
  #   -1: Never a critical hit.
  #    0: Calculate normally.
  #    1: Always a critical hit.
  def pbCritialOverride(user, target); return 0; end

  # Returns whether the move will be a critical hit.
  def pbIsCritical?(user, target)
    return false if target.pbOwnSide.effects[PBEffects::LuckyChant] > 0
    c = 0
    # Ability effects that alter critical hit rate
    if c >= 0 && user.abilityActive?
      c = Battle::AbilityEffects.triggerCriticalCalcFromUser(user.ability, user, target, c)
    end
    if c >= 0 && target.abilityActive? && !target.beingMoldBroken?
      c = Battle::AbilityEffects.triggerCriticalCalcFromTarget(target.ability, user, target, c)
    end
    # Item effects that alter critical hit rate
    if c >= 0 && user.itemActive?
      c = Battle::ItemEffects.triggerCriticalCalcFromUser(user.item, user, target, c)
    end
    if c >= 0 && target.itemActive?
      c = Battle::ItemEffects.triggerCriticalCalcFromTarget(target.item, user, target, c)
    end
	  if user.effects[PBEffects::RevengeBelt] && user.itemActive?
      user.effects[PBEffects::RevengeBelt] = false
      return true
    end
    return false if c < 0
    # Move-specific "always/never a critical hit" effects
    case pbCritialOverride(user, target)
    when 1  then return true
    when -1 then return false
    end
    # Other effects
    return true if c > 50   # Merciless
    return true if user.effects[PBEffects::LaserFocus] > 0
    return true if user.hasActiveItem?(:BERSERKERBRACELET)
    return true if target.effects[PBEffects::DropGuardActive]
    c += 1 if highCriticalRate?
    c += user.criticalHitRate
    c += 1 if user.effects[PBEffects::WarCryActive]
	  c += 1 if user.hasActiveItem?(:CHOICESCOPE) && (self.accuracy == 0 || self.accuracy == 100)
    c += 1 if user.inHyperMode? && @type == :SHADOW
    # Set up the critical hit ratios
    ratios = CRITICAL_HIT_RATIOS
    c = ratios.length - 1 if c >= ratios.length
    # Calculation
    return true if ratios[c] == 1
    r = @battle.pbRandom(ratios[c])
    return true if r == 0
    if r == 1 && Settings::AFFECTION_EFFECTS && @battle.internalBattle &&
       user.pbOwnedByPlayer? && user.affection_level == 5 && !target.mega? && !target.megaEqualizer?
      target.damageState.affection_critical = true
      return true
    end
    return false
  end

  #=============================================================================
  # Damage calculation
  #=============================================================================
  def pbBaseDamage(baseDmg, user, target);              return baseDmg;    end
  def pbBaseDamageMultiplier(damageMult, user, target); return damageMult; end
  def pbModifyDamage(damageMult, user, target);         return damageMult; end

  def pbGetAttackStats(user, target)
    if pbSpecialMove?(user)
      return user.spatk, user.modifiedStages[:SPECIAL_ATTACK] + 6
    end
    return user.attack, user.modifiedStages[:ATTACK] + 6
  end

  def pbGetDefenseStats(user, target)
    if pbSpecialMove?(user) || (pbContactMove?(user) && user.hasActiveAbility?(:CACOPHONY))
      return target.spdef, target.modifiedStages[:SPECIAL_DEFENSE] + 6
    end
    return target.defense, target.modifiedStages[:DEFENSE] + 6
  end

  def pbCalcDamage(user, target, numTargets = 1)
    return if statusMove?
    if target.damageState.disguise || target.damageState.iceFace
      target.damageState.calcDamage = 1
      return
    end
    stageMul = [2, 2, 2, 2, 2, 2, 2, 3, 4, 5, 6, 7, 8, 9]
    stageDiv = [8, 7, 6, 5, 4, 3, 2, 2, 2, 2, 2, 2, 2, 2]
    # Get the move's type
    type = @calcType   # nil is treated as physical
    # Calculate whether this hit deals critical damage
    target.damageState.critical = pbIsCritical?(user, target)
    # Calcuate base power of move
    baseDmg = pbBaseDamage(@baseDamage, user, target)
    # Calculate user's attack stat
    atk, atkStage = pbGetAttackStats(user, target)
    if !target.hasActiveAbility?(:UNAWARE) || target.beingMoldBroken?
      atkStage = 6 if target.damageState.critical && atkStage < 6
      atk = (atk.to_f * stageMul[atkStage] / stageDiv[atkStage]).floor
    end
    # Calculate target's defense stat
    defense, defStage = pbGetDefenseStats(user, target)
    if !user.hasActiveAbility?(:UNAWARE)
      defStage = 6 if target.damageState.critical && defStage > 6
      defense = (defense.to_f * stageMul[defStage] / stageDiv[defStage]).floor
    end
    # Calculate all multiplier effects
    multipliers = {
      :base_damage_multiplier  => 1.0,
      :attack_multiplier       => 1.0,
      :defense_multiplier      => 1.0,
      :final_damage_multiplier => 1.0
    }
    pbCalcDamageMultipliers(user, target, numTargets, type, baseDmg, multipliers)
    # Main damage calculation
    baseDmg = [(baseDmg * multipliers[:base_damage_multiplier]).round, 1].max
    # Master's Belt (base damage of at least 90)
    if user.hasActiveItem?(:MASTERSBELT) && user.pbHasType?(:FIGHTING) && !multiHitMove? && type == :FIGHTING
      baseDmg = [baseDmg, 90].max
    end
    atk     = [(atk     * multipliers[:attack_multiplier]).round, 1].max
    defense = [(defense * multipliers[:defense_multiplier]).round, 1].max
    damage  = ((((2.0 * user.level / 5) + 2).floor * baseDmg * atk / defense).floor / 50).floor + 2
    damage  = [(damage * multipliers[:final_damage_multiplier]).round, 1].max
    target.damageState.calcDamage = damage
  end

  def pbCalcDamageMultipliers(user, target, numTargets, type, baseDmg, multipliers)
    # Global abilities
    if (@battle.pbCheckGlobalAbility(:DARKAURA) && type == :DARK) ||
       (@battle.pbCheckGlobalAbility(:FAIRYAURA) && type == :FAIRY)
      if @battle.pbCheckGlobalAbility(:AURABREAK)
        multipliers[:base_damage_multiplier] *= 2 / 3.0
      else
        multipliers[:base_damage_multiplier] *= 4 / 3.0
      end
    end
    # Treasures of Ruin
    if @battle.pbCheckGlobalAbility(:TABLETSOFRUIN) && user.ability_id != :TABLETSOFRUIN
      multipliers[:base_damage_multiplier] *= 3 / 4.0 if pbPhysicalMove?(user)
    end
    if @battle.pbCheckGlobalAbility(:VESSELOFRUIN) && user.ability_id != :VESSELOFRUIN
      multipliers[:base_damage_multiplier] *= 3 / 4.0 if pbSpecialMove?(user)
    end
    if @battle.pbCheckGlobalAbility(:SWORDOFRUIN) && target.ability_id != :SWORDOFRUIN
      if @battle.field.effects[PBEffects::WonderRoom] > 0
        multipliers[:defense_multiplier] *= 3 / 4.0 if pbSpecialMove?(user)
      else
        multipliers[:defense_multiplier] *= 3 / 4.0 if pbPhysicalMove?(user)
      end
    end
    if @battle.pbCheckGlobalAbility(:BEADSOFRUIN) && target.ability_id != :BEADSOFRUIN
      if @battle.field.effects[PBEffects::WonderRoom] > 0
        multipliers[:defense_multiplier] *= 3 / 4.0 if pbPhysicalMove?(user)
      else
        multipliers[:defense_multiplier] *= 3 / 4.0 if pbSpecialMove?(user)
      end
    end
    # Ability effects that alter damage
    if user.abilityActive?
      Battle::AbilityEffects.triggerDamageCalcFromUser(
        user.ability, user, target, self, multipliers, baseDmg, type
      )
    end
    # NOTE: It's odd that the user's Mold Breaker prevents its partner's
    #       beneficial abilities (i.e. Flower Gift boosting Atk), but that's
    #       how it works.
    user.allAllies.each do |b|
      next if !b.abilityActive? || b.beingMoldBroken?
      Battle::AbilityEffects.triggerDamageCalcFromAlly(
        b.ability, user, target, self, multipliers, baseDmg, type
      )
    end
    if target.abilityActive?
      if !target.beingMoldBroken?
        Battle::AbilityEffects.triggerDamageCalcFromTarget(
          target.ability, user, target, self, multipliers, baseDmg, type
        )
      end
      Battle::AbilityEffects.triggerDamageCalcFromTargetNonIgnorable(
        target.ability, user, target, self, multipliers, baseDmg, type
      )
    end
    target.allAllies.each do |b|
      next if !b.abilityActive? || b.beingMoldBroken?
      Battle::AbilityEffects.triggerDamageCalcFromTargetAlly(
        b.ability, user, target, self, multipliers, baseDmg, type
      )
    end
    # Item effects that alter damage
    if user.itemActive?
      Battle::ItemEffects.triggerDamageCalcFromUser(
        user.item, user, target, self, multipliers, baseDmg, type
      )
    end
    if target.itemActive?
      Battle::ItemEffects.triggerDamageCalcFromTarget(
        target.item, user, target, self, multipliers, baseDmg, type
      )
    end
    # Parental Bond's second attack
    if user.effects[PBEffects::ParentalBond] == 1
      multipliers[:base_damage_multiplier] /= (Settings::MECHANICS_GENERATION >= 7) ? 4 : 2
    end
    # Other
    if user.effects[PBEffects::MeFirst]
      multipliers[:base_damage_multiplier] *= 1.5
    end
    if user.effects[PBEffects::HelpingHand] && !self.is_a?(Battle::Move::Confusion)
      multipliers[:base_damage_multiplier] *= 1.5
    end
    if user.effects[PBEffects::Charge] > 0 && type == :ELECTRIC
      multipliers[:base_damage_multiplier] *= 2
    end
    if target.effects[PBEffects::Vulnerable]
      multipliers[:final_damage_multiplier] *= 2
    end
    # Mud Sport
    if type == :ELECTRIC
      if @battle.allBattlers.any? { |b| b.effects[PBEffects::MudSport] }
        multipliers[:base_damage_multiplier] /= 3
      end
      if @battle.field.effects[PBEffects::MudSportField] > 0
        multipliers[:base_damage_multiplier] /= 3
      end
    end
    # Water Sport
    if type == :FIRE
      if @battle.allBattlers.any? { |b| b.effects[PBEffects::WaterSport] }
        multipliers[:base_damage_multiplier] /= 3
      end
      if @battle.field.effects[PBEffects::WaterSportField] > 0
        multipliers[:base_damage_multiplier] /= 3
      end
    end
    # Terrain moves
    terrain_multiplier = (Settings::MECHANICS_GENERATION >= 8) ? 1.3 : 1.5
    case @battle.field.terrain
    when :Electric
      multipliers[:base_damage_multiplier] *= terrain_multiplier if type == :ELECTRIC && user.affectedByTerrain?
    when :Grassy
      multipliers[:base_damage_multiplier] *= terrain_multiplier if type == :GRASS && user.affectedByTerrain?
    when :Psychic
      multipliers[:base_damage_multiplier] *= terrain_multiplier if type == :PSYCHIC && user.affectedByTerrain?
    when :Misty
      multipliers[:base_damage_multiplier] /= 2 if type == :DRAGON && target.affectedByTerrain?
    when :Lava
      multipliers[:base_damage_multiplier] *= 1.3 if type == :FIRE && user.affectedByTerrain?
    when :Crystal
      multipliers[:base_damage_multiplier] *= terrain_multiplier if type == :CRYSTAL && user.affectedByTerrain?
    when :Icy
      multipliers[:base_damage_multiplier] /= 2 if type == :FIGHTING && target.affectedByTerrain?
      multipliers[:base_damage_multiplier] *= terrain_multiplier if type == :ICE && user.affectedByTerrain?
    when :Sticky
      multipliers[:base_damage_multiplier] /= 2 if pbContactMove?(user) && !user.pbHasType?(:POISON) && user.affectedByTerrain?
    end
    # Badge multipliers
    if @battle.internalBattle
      if user.pbOwnedByPlayer?
        if pbPhysicalMove?(user) && @battle.pbPlayer.badge_count >= Settings::NUM_BADGES_BOOST_ATTACK
          multipliers[:attack_multiplier] *= 1.1
        elsif pbSpecialMove?(user) && @battle.pbPlayer.badge_count >= Settings::NUM_BADGES_BOOST_SPATK
          multipliers[:attack_multiplier] *= 1.1
        end
      end
      if target.pbOwnedByPlayer?
        if pbPhysicalMove?(user) && @battle.pbPlayer.badge_count >= Settings::NUM_BADGES_BOOST_DEFENSE
          multipliers[:defense_multiplier] *= 1.1
        elsif pbSpecialMove?(user) && @battle.pbPlayer.badge_count >= Settings::NUM_BADGES_BOOST_SPDEF
          multipliers[:defense_multiplier] *= 1.1
        end
      end
    end
    # Typology damage boost
    if type == user.typology.damage_boost_type
      multipliers[:final_damage_multiplier] *= 1.1
    end
    # Multi-targeting attacks
    if numTargets > 1
      multipliers[:final_damage_multiplier] *= 0.75
    end
    # Weather
    weather_type = target.effectiveWeather
    weather_type = :Sun if user.hasActiveAbility?(:MEGASOL)
    case weather_type
    when :Sun, :HarshSun
      case type
      when :FIRE
        multipliers[:final_damage_multiplier] *= 1.5
      when :WATER
        if @function == "IncreasePowerInSun" &&
           ([:Sun, :HarshSun].include?(user.effectiveWeather) || user.hasActiveAbility?(:MEGASOL))
          multipliers[:final_damage_multiplier] *= 1.5
        else
          multipliers[:final_damage_multiplier] /= 2
        end
      end
    when :Rain, :HeavyRain, :Thunderstorm
      case type
      when :FIRE
        multipliers[:final_damage_multiplier] /= 2
      when :WATER
        multipliers[:final_damage_multiplier] *= 1.5
      when :ELECTRIC
        multipliers[:final_damage_multiplier] *= 1.5 if user.effectiveWeather == :Thunderstorm
      end
    when :Sandstorm
      if target.pbHasType?(:ROCK) && (pbSpecialMove?(user) || @function == "UseTargetSpDefInsteadOfTargetDefense") && @function != "UseTargetDefenseInsteadOfTargetSpDef"
        multipliers[:defense_multiplier] *= 1.5
      end
    when :Snowstorm
      if target.pbHasType?(:ICE) && (pbPhysicalMove?(user) || @function_code == "UseTargetDefenseInsteadOfTargetSpDef") && @function != "UseTargetSpDefInsteadOfTargetDefense"
        multipliers[:defense_multiplier] *= 1.5
      end
    end
    # Critical hits
    if target.damageState.critical
      if Settings::NEW_CRITICAL_HIT_RATE_MECHANICS
        multipliers[:final_damage_multiplier] *= 1.5
      else
        multipliers[:final_damage_multiplier] *= 2
      end
    end
    # Random variance
    if !self.is_a?(Battle::Move::Confusion)
      random = 85 + @battle.pbRandom(16)
      multipliers[:final_damage_multiplier] *= random / 100.0
    end
    # STAB
    if type && user.pbHasType?(type)
      if user.hasActiveAbility?([:ADAPTABILITY, :OMNIGENE]) || user.hasActiveItem?(:FOCUSBELT)
        multipliers[:final_damage_multiplier] *= 2
      else
        multipliers[:final_damage_multiplier] *= 1.5
      end
	  elsif user.hasActiveItem?(:FOCUSBELT)
      multipliers[:final_damage_multiplier] *= 0.7
    end
    # Wet Ice Charm
    if user.pbHasType?(:ICE) && type == :WATER && user.hasActiveItem?(:WETICECHARM)
      multipliers[:final_damage_multiplier] *= 1.5
    end
    # Dragonheart Gem
    if user.pbHasType?(:DRAGON) && type == :FIRE && user.hasActiveItem?(:DRAGONHEARTGEM)
      multipliers[:final_damage_multiplier] *= 1.5
    end
    # Crystal Moves
    if type == :CRYSTAL && !user.pbHasType?(type)
      multipliers[:final_damage_multiplier] *= 0.5
    end
    # Monarch
    if !b.beingMoldBroken?
      battlersAndParty = @battle.pbGetBattlersAndParty(user.index)
      for b in battlersAndParty[0]
        next if b.fainted?
        if b.hasActiveAbility?(:MONARCH) && user.pbTypes(true).intersection(b.pbTypes(true)).length > 0
          multipliers[:final_damage_multiplier] *= 1.25
        end
      end
      for p in battlersAndParty[1]
        next if !p || p.egg? || p.fainted?
        if p.hasAbility?(:MONARCH) && user.pbTypes(true).intersection(p.types).length > 0
          multipliers[:final_damage_multiplier] *= 1.25
        end
      end
    end
    # Type effectiveness
    multipliers[:final_damage_multiplier] *= target.damageState.typeMod.to_f / Effectiveness::NORMAL_EFFECTIVE
    # Burn
    if user.status == :BURN && pbPhysicalMove?(user) && damageReducedByBurn? &&
       !user.hasActiveAbility?(:GUTS)
      multipliers[:final_damage_multiplier] /= 2
    end
    # Aurora Veil, Reflect, Light Screen
    if !ignoresReflect? && !target.damageState.critical &&
       !user.hasActiveAbility?(:INFILTRATOR)
      if target.pbOwnSide.effects[PBEffects::AuroraVeil] > 0
        if @battle.singleBattle?
          multipliers[:final_damage_multiplier] /= 2
        else
          multipliers[:final_damage_multiplier] *= 2 / 3.0
        end
      elsif target.pbOwnSide.effects[PBEffects::Reflect] > 0 && pbPhysicalMove?(user)
        if @battle.singleBattle?
          multipliers[:final_damage_multiplier] /= 2
        else
          multipliers[:final_damage_multiplier] *= 2 / 3.0
        end
      elsif target.pbOwnSide.effects[PBEffects::LightScreen] > 0 && pbSpecialMove?(user)
        if @battle.singleBattle?
          multipliers[:final_damage_multiplier] /= 2
        else
          multipliers[:final_damage_multiplier] *= 2 / 3.0
        end
      end
    end
    # Minimize
    if target.effects[PBEffects::Minimize] && tramplesMinimize?
      multipliers[:final_damage_multiplier] *= 2
    end
    # Risci Berry
    if user.effects[PBEffects::RisciBerryActive] && Effectiveness.super_effective?(target.damageState.typeMod)
      multipliers[:final_damage_multiplier] *= 2
    end
    if target.effects[PBEffects::RisciBerryActive] && Effectiveness.super_effective?(target.damageState.typeMod)
      multipliers[:final_damage_multiplier] *= 2
    end
    # Distraction
    if target.effects[PBEffects::DistractionActive]
      multipliers[:final_damage_multiplier] *= 1.5
    end
    # Mystic Edge
    if target.effects[PBEffects::MysticEdgeActive]
      multipliers[:defense_multiplier] *= 1.2
    end
    # Shower
    if target.effects[PBEffects::ShowerTurnCount] > 0
      if type == :FIRE
        multipliers[:defense_multiplier] *= 1.5
      elsif type == :ELECTRIC
        multipliers[:defense_multiplier] /= 4
      end
    end
    # Ritual
    if @battle.field.effects[PBEffects::Ritual] > 0
      if [:GHOST, :DARK, :MYSTIC].include?(type)
        multipliers[:final_damage_multiplier] *= 1.5
      elsif [:LIGHT, :FAIRY, :PSYCHIC].include?(type)
        multipliers[:final_damage_multiplier] /= 2
      end
    end
    # Pain Amplifier
    if @battle.field.effects[PBEffects::PainAmplifier] > 0
      multipliers[:final_damage_multiplier] *= 1.5
    end
    # Perform
    if @battle.field.effects[PBEffects::Perform] > 0 && type == :SOUND
      multipliers[:final_damage_multiplier] *= 1.5
    end
    # Power Scream
    if @battle.field.effects[PBEffects::PowerScream] > 0
      multipliers[:final_damage_multiplier] *= 2
    end
    # Move-specific base damage modifiers
    multipliers[:base_damage_multiplier] = pbBaseDamageMultiplier(multipliers[:base_damage_multiplier], user, target)
    # Move-specific final damage modifiers
    multipliers[:final_damage_multiplier] = pbModifyDamage(multipliers[:final_damage_multiplier], user, target)
  end

  #=============================================================================
  # Additional effect chance
  #=============================================================================
  def pbAdditionalEffectChance(user, target, effectChance = 0)
    return 0 if target.hasActiveAbility?(:SHIELDDUST) && !target.beingMoldBroken?
    ret = (effectChance > 0) ? effectChance : @addlEffect
    if (Settings::MECHANICS_GENERATION >= 6 || @function != "EffectDependsOnEnvironment") &&
       (user.hasActiveAbility?(:SERENEGRACE) || user.pbOwnSide.effects[PBEffects::Rainbow] > 0 || user.effects[PBEffects::Encourage])
      ret *= 2
    end
    ret = 100 if $DEBUG && Input.press?(Input::CTRL)
    return ret
  end

  # NOTE: Flinching caused by a move's effect is applied in that move's code,
  #       not here.
  def pbFlinchChance(user, target)
    return 0 if flinchingMove?
    return 0 if !target.affectedByAdditionalEffects?
    return 0 if target.hasActiveAbility?(:SHIELDDUST) && !target.beingMoldBroken?
    ret = 0
    if user.hasActiveAbility?(:STENCH, true) ||
       user.hasActiveItem?([:KINGSROCK, :RAZORFANG], true)
      ret = 10
    end
    ret *= 2 if user.hasActiveAbility?(:SERENEGRACE) ||
                user.pbOwnSide.effects[PBEffects::Rainbow] > 0 ||
                user.effects[PBEffects::Encourage]
    return ret
  end
end
