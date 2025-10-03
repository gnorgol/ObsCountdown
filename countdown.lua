obs = obslua

-- Variables globales
countdown_duration = 300 -- Durée en secondes (5 minutes par défaut)
countdown_active = false
countdown_remaining = 0
text_source_name = ""
countdown_format = "Le stream commence dans: %02d:%02d"

-- Description du script
function script_description()
    return "Script de compte à rebours pour OBS\n\n" ..
           "Affiche un compte à rebours sur une source de texte.\n" ..
           "Parfait pour une scène 'Starting Soon'."
end

-- Propriétés du script
function script_properties()
    local props = obs.obs_properties_create()
    
    -- Liste des sources de texte
    local p = obs.obs_properties_add_list(props, "text_source", "Source de texte", 
                                         obs.OBS_COMBO_TYPE_EDITABLE, 
                                         obs.OBS_COMBO_FORMAT_STRING)
    
    -- Ajouter toutes les sources disponibles
    local sources = obs.obs_enum_sources()
    if sources ~= nil then
        for _, source in ipairs(sources) do
            local source_id = obs.obs_source_get_id(source)
            -- Détecter tous les types de sources de texte possibles
            if source_id == "text_gdiplus" or 
               source_id == "text_ft2_source" or 
               source_id == "text_gdiplus_v2" or
               source_id == "text_gdiplus_v3" or
               string.find(source_id, "text") then
                local name = obs.obs_source_get_name(source)
                obs.obs_property_list_add_string(p, name, name)
            end
        end
    end
    obs.source_list_release(sources)
    
    -- Durée du compte à rebours
    obs.obs_properties_add_int(props, "countdown_duration", "Durée (secondes)", 1, 7200, 1)
    
    -- Format d'affichage
    obs.obs_properties_add_text(props, "countdown_format", "Format d'affichage", obs.OBS_TEXT_DEFAULT)
    
    -- Boutons de contrôle
    obs.obs_properties_add_button(props, "start_button", "Démarrer", start_countdown)
    obs.obs_properties_add_button(props, "stop_button", "Arrêter", stop_countdown)
    obs.obs_properties_add_button(props, "reset_button", "Réinitialiser", reset_countdown)
    
    return props
end

-- Valeurs par défaut
function script_defaults(settings)
    obs.obs_data_set_default_int(settings, "countdown_duration", 300)
    obs.obs_data_set_default_string(settings, "countdown_format", "Le stream commence dans: %02d:%02d")
end

-- Mise à jour des paramètres
function script_update(settings)
    countdown_duration = obs.obs_data_get_int(settings, "countdown_duration")
    text_source_name = obs.obs_data_get_string(settings, "text_source")
    countdown_format = obs.obs_data_get_string(settings, "countdown_format")
    
    if not countdown_active then
        countdown_remaining = countdown_duration
    end
end

-- Démarrage du compte à rebours
function start_countdown(props, p)
    if text_source_name == "" then
        return false
    end
    
    countdown_active = true
    countdown_remaining = countdown_duration
    obs.timer_add(countdown_tick, 1000)
    
    return true
end

-- Arrêt du compte à rebours
function stop_countdown(props, p)
    countdown_active = false
    obs.timer_remove(countdown_tick)
    
    return true
end

-- Réinitialisation du compte à rebours
function reset_countdown(props, p)
    countdown_active = false
    countdown_remaining = countdown_duration
    obs.timer_remove(countdown_tick)
    update_text_source()
    
    return true
end

-- Tick du compte à rebours
function countdown_tick()
    if not countdown_active then
        obs.timer_remove(countdown_tick)
        return
    end
    
    if countdown_remaining > 0 then
        countdown_remaining = countdown_remaining - 1
        update_text_source()
    else
        countdown_active = false
        obs.timer_remove(countdown_tick)
        -- Affiche un message de fin
        local source = obs.obs_get_source_by_name(text_source_name)
        if source ~= nil then
            local settings = obs.obs_data_create()
            obs.obs_data_set_string(settings, "text", "Le stream va bientôt commencer !")
            obs.obs_source_update(source, settings)
            obs.obs_data_release(settings)
            obs.obs_source_release(source)
        end
    end
end

-- Mise à jour de la source de texte
function update_text_source()
    local source = obs.obs_get_source_by_name(text_source_name)
    if source ~= nil then
        local minutes = math.floor(countdown_remaining / 60)
        local seconds = countdown_remaining % 60
        
        local text = string.format(countdown_format, minutes, seconds)
        
        local settings = obs.obs_data_create()
        obs.obs_data_set_string(settings, "text", text)
        obs.obs_source_update(source, settings)
        obs.obs_data_release(settings)
        obs.obs_source_release(source)
    end
end

-- Chargement du script
function script_load(settings)
    -- Initialisation du compte à rebours
    countdown_remaining = countdown_duration
end

-- Déchargement du script
function script_unload()
    obs.timer_remove(countdown_tick)
end
