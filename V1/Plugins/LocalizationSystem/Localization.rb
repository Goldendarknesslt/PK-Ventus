class SingleValueOption; end

module LocalizationSystem
  LOCALIZATION_PATH = "Localizations/"
  
  @@moves_translations = {}
  @@items_translations = {}
  @@abilities_translations = {}
  @@current_locale = nil
  
  def self.loadLocale(folder)
    locale_path = LOCALIZATION_PATH + folder + "/"
    return false if !FileTest.directory?(locale_path)
    
    @@moves_translations.clear
    @@items_translations.clear
    @@abilities_translations.clear
    
    loadTranslationFile(locale_path + "moves.txt", @@moves_translations)
    loadTranslationFile(locale_path + "items.txt", @@items_translations)
    loadTranslationFile(locale_path + "abilities.txt", @@abilities_translations)
    
    @@current_locale = folder
    return true
  end
  
  def self.loadTranslationFile(filepath, target_hash)
    paths_to_try = [filepath, filepath.downcase, filepath.capitalize]
    actual_path = nil
    paths_to_try.each do |p|
      if FileTest.exist?(p)
        actual_path = p
        break
      end
    end
    return if !actual_path
    
    File.open(actual_path, "r:utf-8") do |f|
      f.each_line do |line|
        line = line.strip
        next if line.length == 0 || line[0] == ?#
        
        if line.include?("=")
          key, value = line.split("=", 2)
          key = key.strip.upcase
          value = value.strip
          
          target_hash[key.to_sym] = value
        end
      end
    end
  end
  
  def self.clearLocale
    @@moves_translations.clear
    @@items_translations.clear
    @@abilities_translations.clear
    @@current_locale = nil
  end
  
  def self.getMoveTranslation(id)
    return @@moves_translations[id] if @@moves_translations[id]
    return nil
  end
  
  def self.getItemTranslation(id)
    return @@items_translations[id] if @@items_translations[id]
    return nil
  end
  
  def self.getAbilityTranslation(id)
    return @@abilities_translations[id] if @@abilities_translations[id]
    return nil
  end
  
  def self.isActive?
    return !@@current_locale.nil?
  end
  
  def self.getCurrentLocale
    return @@current_locale
  end
end

#===============================================================================
# GameData Overrides for translation injection
#===============================================================================
module GameData
  class Move
    alias _localization_name name
    def name
      if LocalizationSystem.isActive?
        translated = LocalizationSystem.getMoveTranslation(@id)
        return translated if translated
      end
      return _localization_name
    end
  end

  class Item
    alias _localization_name name
    def name
      if LocalizationSystem.isActive?
        translated = LocalizationSystem.getItemTranslation(@id)
        return translated if translated
      end
      return _localization_name
    end
  end

  class Ability
    alias _localization_name name
    def name
      if LocalizationSystem.isActive?
        translated = LocalizationSystem.getAbilityTranslation(@id)
        return translated if translated
      end
      return _localization_name
    end
  end
end

#===============================================================================
# Options Menu Integration
#===============================================================================
class PokemonSystem
  attr_accessor :spanish_locale
  attr_accessor :always_run
  
  alias _locale_initialize initialize unless method_defined?(:_locale_initialize)
  def initialize
    _locale_initialize
    @spanish_locale = 0 # 0 = Castellano, 1 = Latino
    @always_run = 0     # 0 = Desactivado, 1 = Activado
  end
end

MenuHandlers.add(:options_menu, :spanish_locale, {
  "name"        => _INTL("Español"),
  "order"       => 20,
  "type"        => SingleValueOption,
  "parameters"  => [_INTL("Castellano"), _INTL("Latino")],
  "description" => _INTL("Elige la variante de español (Castellano o Latino)."),
  "get_proc"    => proc { next $PokemonSystem.spanish_locale || 0 },
  "set_proc"    => proc { |value, _scene|
    $PokemonSystem.spanish_locale = value
    if value == 1
      LocalizationSystem.loadLocale("Latam")
    else
      LocalizationSystem.clearLocale
    end
  }
})

#===============================================================================
# Load settings on save load / game startup
#===============================================================================
if defined?(PokemonLoadScreen)
  class PokemonLoadScreen
    alias _localization_pbStartLoadScreen pbStartLoadScreen unless method_defined?(:_localization_pbStartLoadScreen)
    def pbStartLoadScreen
      res = _localization_pbStartLoadScreen
      if $PokemonSystem && $PokemonSystem.spanish_locale == 1
        LocalizationSystem.loadLocale("Latam")
      else
        LocalizationSystem.clearLocale
      end
      return res
    end
  end
elsif defined?(PokemonLoad)
  class PokemonLoad
    alias _localization_pbStartLoadScreen pbStartLoadScreen unless method_defined?(:_localization_pbStartLoadScreen)
    def pbStartLoadScreen
      res = _localization_pbStartLoadScreen
      if $PokemonSystem && $PokemonSystem.spanish_locale == 1
        LocalizationSystem.loadLocale("Latam")
      else
        LocalizationSystem.clearLocale
      end
      return res
    end
  end
end

#===============================================================================
# Auto-Run Option Integration
#===============================================================================
MenuHandlers.add(:options_menu, :always_run, {
  "name"        => _INTL("Siempre Correr"),
  "order"       => 21,
  "type"        => SingleValueOption,
  "parameters"  => [_INTL("No"), _INTL("Sí")],
  "description" => _INTL("Permite correr automáticamente sin tener que pulsar ningún botón."),
  "get_proc"    => proc { next $PokemonSystem.always_run || 0 },
  "set_proc"    => proc { |value, _scene|
    $PokemonSystem.always_run = value
  }
})



module Input
  class << self
    alias _localization_update update unless method_defined?(:_localization_update)
    def update
      _localization_update
      if !defined?($_running_shoes_aliased) && defined?(Game_Player) && Game_Player.method_defined?(:pbCanRun?)
        $_running_shoes_aliased = true


        # Renombrar Interruptor 70 a "orbe_siempre_cargado" y 80 a "multimecanicas" en la base de datos
        system_data = load_data("Data/System.rxdata") rescue nil
        if system_data && system_data.respond_to?(:switches)
          changed = false
          if system_data.switches[70] != "orbe_siempre_cargado"
            system_data.switches[70] = "orbe_siempre_cargado"
            changed = true
          end
          if system_data.switches[80] != "multimecanicas"
            system_data.switches[80] = "multimecanicas"
            changed = true
          end
          save_data(system_data, "Data/System.rxdata") if changed
          
          # Volcar la lista de todos los interruptores con nombre a un archivo de texto
          File.open("switches_list.txt", "w") do |f|
            system_data.switches.each_with_index do |name, idx|
              next if idx == 0 || name.nil? || name.empty?
              f.write("Interruptor #{idx}: #{name}\n")
            end
          end
        end
        # Registrar en los metadatos de versiones antiguas de Essentials (v19 y anteriores)
        if defined?(PokemonMetadata) && defined?(PokemonMetadata::NonGlobalTypes)
          PokemonMetadata::NonGlobalTypes["MultipleGimmicks"] = [40, "b"]
        end
        if defined?(MapScreenScene) && defined?(MapScreenScene::LOCALMAPS)
          if MapScreenScene::LOCALMAPS.none? { |item| item[0] == "MultipleGimmicks" }
            MapScreenScene::LOCALMAPS.push([
              "MultipleGimmicks", BooleanProperty,
              "En verdadero, permite usar más de una mecánica (Mega, Z, Dinamax, Tera) en el mismo combate."
            ])
          end
        end
        Game_Player.class_eval do
          alias _running_shoes_pbCanRun? pbCanRun? unless method_defined?(:_running_shoes_pbCanRun?)
          def pbCanRun?
            return false if $game_temp.in_menu
            
            if $PokemonSystem && $PokemonSystem.always_run == 1
              terrain = pbGetTerrainTag
              input = !Input.press?(Input::A) && !Input.press?(Input::ACTION) rescue !Input.press?(Input::A)
              
              only_walk = false
              if defined?(PBTerrain) && PBTerrain.respond_to?(:onlyWalk?)
                only_walk = PBTerrain.onlyWalk?(terrain)
              elsif defined?(GameData::TerrainTag)
                tag = GameData::TerrainTag.try_get(terrain)
                only_walk = tag ? tag.must_walk : false
              end
              
              return input && !only_walk &&
                     $PokemonGlobal &&
                     !$PokemonGlobal.diving && !$PokemonGlobal.surfing && !$PokemonGlobal.bicycle
            end
            
            return _running_shoes_pbCanRun?
          end
        end
      end
    end
  end
end

#===============================================================================
# Allow multiple special battle mechanics to coexist on the same Pokémon
#===============================================================================
class Battle::Battler
  alias _multiple_gimmicks_hasEligibleAction? hasEligibleAction? unless method_defined?(:_multiple_gimmicks_hasEligibleAction?)
  def hasEligibleAction?(*args)
    return false
  end
end

class Battle
  def pbHasUsedAnySpecialAction?(idxBattler)
    battler = @battlers[idxBattler]
    return false if !battler
    side = battler.idxOwnSide
    owner = pbGetOwnerIndexFromBattlerIndex(idxBattler)
    
    used_mega = (@megaEvolution && @megaEvolution[side] && @megaEvolution[side][owner] != -1) rescue false
    used_tera = (@terastallize && @terastallize[side] && @terastallize[side][owner] != -1) rescue false
    used_dmax = (@dynamax && @dynamax[side] && @dynamax[side][owner] != -1) rescue false
    used_zmove = (@zmove && @zmove[side] && @zmove[side][owner] != -1) rescue false
    
    return (used_mega || used_tera || used_dmax || used_zmove)
  end
  
  def pbCanUseMultipleGimmicks?
    # 1. Activado temporalmente mediante el Interruptor 80
    return true if $game_switches && $game_switches[80]
    # 2. Activado porque el mapa actual tiene "MultipleGimmicks = true" en map_metadata.txt
    if $game_map
      # Intentar leer mediante el sistema antiguo pbGetMetadata (v19 y anteriores)
      if defined?(MetadataMultipleGimmicks) && respond_to?(:pbGetMetadata)
        val = pbGetMetadata($game_map.map_id, MetadataMultipleGimmicks) rescue nil
        return true if val == true
      end
      # Intentar leer mediante el sistema moderno GameData::MapMetadata (v20+)
      if defined?(GameData) && defined?(GameData::MapMetadata)
        map_data = GameData::MapMetadata.try_get($game_map.map_id) rescue nil
        return true if map_data && map_data.respond_to?(:multiple_gimmicks) && map_data.multiple_gimmicks
      end
    end
    return false
  end
  
  alias _multiple_gimmicks_pbCanMegaEvolve? pbCanMegaEvolve? unless method_defined?(:_multiple_gimmicks_pbCanMegaEvolve?)
  def pbCanMegaEvolve?(idxBattler)
    if !pbCanUseMultipleGimmicks?
      return false if pbHasUsedAnySpecialAction?(idxBattler)
    end
    return _multiple_gimmicks_pbCanMegaEvolve?(idxBattler)
  end
  
  alias _multiple_gimmicks_pbCanTerastallize? pbCanTerastallize? unless method_defined?(:_multiple_gimmicks_pbCanTerastallize?)
  def pbCanTerastallize?(idxBattler)
    if !pbCanUseMultipleGimmicks?
      return false if pbHasUsedAnySpecialAction?(idxBattler)
    end
    return _multiple_gimmicks_pbCanTerastallize?(idxBattler)
  end
  
  alias _multiple_gimmicks_pbCanDynamax? pbCanDynamax? unless method_defined?(:_multiple_gimmicks_pbCanDynamax?)
  def pbCanDynamax?(idxBattler)
    if !pbCanUseMultipleGimmicks?
      return false if pbHasUsedAnySpecialAction?(idxBattler)
    end
    return _multiple_gimmicks_pbCanDynamax?(idxBattler)
  end
  
  alias _multiple_gimmicks_pbCanZMove? pbCanZMove? unless method_defined?(:_multiple_gimmicks_pbCanZMove?)
  def pbCanZMove?(idxBattler)
    if !pbCanUseMultipleGimmicks?
      return false if pbHasUsedAnySpecialAction?(idxBattler)
    end
    return _multiple_gimmicks_pbCanZMove?(idxBattler)
  end
end

#===============================================================================
# Definición de la constante de Metadatos
#===============================================================================
unless defined?(MetadataMultipleGimmicks)
  MetadataMultipleGimmicks = 40
end

#===============================================================================
# Registro en los metadatos de versiones modernas de Essentials (v20 en adelante)
#===============================================================================
module GameData
  class MapMetadata
    attr_reader :multiple_gimmicks rescue nil

    class << self
      if method_defined?(:schema)
        alias _multiple_gimmicks_schema schema unless method_defined?(:_multiple_gimmicks_schema)
        def schema
          ret = _multiple_gimmicks_schema
          ret["MultipleGimmicks"] = [:multiple_gimmicks, "b"]
          return ret
        end
      end
    end

    if method_defined?(:initialize)
      alias _multiple_gimmicks_initialize initialize unless method_defined?(:_multiple_gimmicks_initialize)
      def initialize(hash)
        _multiple_gimmicks_initialize(hash)
        @multiple_gimmicks = hash[:multiple_gimmicks] || false
      end
    end
  end
end

#===============================================================================
# Permitir elegir el Tipo Estelar (STELLAR) en el menú de Depuración (Debug)
#===============================================================================
alias _stellar_pbChooseTypeList pbChooseTypeList rescue nil
def pbChooseTypeList(defaultMoveID=0, movetype=false)
  # Si GameData::Type no está listo, intentamos usar el método por defecto
  if !defined?(GameData) || !defined?(GameData::Type)
    return _stellar_pbChooseTypeList(defaultMoveID, movetype) if defined?(_stellar_pbChooseTypeList)
    return 0
  end

  cmdwin = pbListWindow([], 200)
  commands = []
  moveDefault = 0
  
  # Cargar todos los tipos normales, incluyendo explícitamente el Tipo Estelar
  GameData::Type.each do |t|
    if !t.pseudo_type || t.id == :STELLAR
      commands.push([t.id, t.name])
    end
  end
  
  commands.sort! { |a, b| a[1] <=> b[1] }
  
  if defaultMoveID.is_a?(Symbol)
    commands.each_with_index { |item, index|
      moveDefault = index if item[0] == defaultMoveID
    }
  elsif defaultMoveID.is_a?(Integer) && defaultMoveID > 0
    commands.each_with_index { |item, index|
      # Mapear el ID antiguo de Essentials al símbolo correspondiente
      moveDefault = index if GameData::Type.get(item[0]).icon_position == defaultMoveID rescue false
    }
  end
  
  realcommands = []
  for command in commands
    realcommands.push(_ISPRINTF("{1:s}", command[1]))
  end
  
  ret = pbCommands2(cmdwin, realcommands, -1, moveDefault, true)
  retval = (ret >= 0) ? commands[ret][0] : nil
  cmdwin.dispose
  return retval
end

#===============================================================================
# Función auxiliar para hacer que un personaje mire a otro (para todas las versiones)
#===============================================================================
def pbTurnToward(charA, charB)
  charA = get_character(charA) if charA.is_a?(Integer)
  charB = get_character(charB) if charB.is_a?(Integer)
  return if !charA || !charB
  sx = charA.x - charB.x
  sy = charA.y - charB.y
  return if sx == 0 && sy == 0
  if sx.abs > sy.abs
    sx > 0 ? charA.turn_left : charA.turn_right
  else
    sy > 0 ? charA.turn_up : charA.turn_down
  end
end


