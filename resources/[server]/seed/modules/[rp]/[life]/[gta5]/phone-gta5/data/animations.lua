--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

PhoneAnimations = {}

PhoneTransitions = {}

PhonePresets = {
    phone = {
        open = { dict = "cellphone@", anim = "cellphone_text_in", flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY, propPhase = 0.3 },
        close = { dict = "cellphone@", anim = "cellphone_text_out", flag = rageE.AF.UPPERBODY | rageE.AF.SECONDARY, propPhase = 0.7 }
    },
    jreadmessages = {
        open = { dict = "amb@world_human_stand_mobile_fat@male@text@enter", anim = "enter", flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY, propPhase = 0.3 },
        close = { dict = "amb@world_human_stand_mobile_fat@male@text@exit", anim = "exit", flag = rageE.AF.UPPERBODY | rageE.AF.SECONDARY, propPhase = 0.7 }
    }
}

PhonePresets.jreadmessages2 = PhonePresets.jreadmessages
PhonePresets.jtextingmale = PhonePresets.jreadmessages

PhonePhoto = {
    open = {
        dict = "cellphone@",
        anim = "cellphone_photo_ent",
        flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
    },
    base = {
        dict = "cellphone@",
        anim = "cellphone_photo_idle",
        flag = rageE.AF.LOOPING | rageE.AF.UPPERBODY | rageE.AF.SECONDARY,
        blendOutSpeed = -1.0
    },
    close = {
        dict = "cellphone@",
        anim = "cellphone_photo_exit",
        flag = rageE.AF.UPPERBODY | rageE.AF.SECONDARY
    }
}

PhonePhotoPortrait = {
    open = {
        dict = "amb@world_human_mobile_film_shocking@male@enter",
        anim = "enter",
        flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
    },
    base = {
        dict = "amb@world_human_mobile_film_shocking@male@base",
        anim = "base",
        flag = rageE.AF.LOOPING | rageE.AF.UPPERBODY | rageE.AF.SECONDARY,
        blendOutSpeed = -1.0
    },
    close = {
        dict = "amb@world_human_mobile_film_shocking@male@exit",
        anim = "exit",
        flag = rageE.AF.UPPERBODY | rageE.AF.SECONDARY
    }
}

PhoneAnimations["default"] = {
    default = {
        onFoot = {
            open = PhonePresets.jtextingmale.open,
            base = {
                dict = "amb@world_human_stand_mobile_fat@male@text@base",
                anim = "base",
                flag = rageE.AF.LOOPING | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            },
            close = PhonePresets.jtextingmale.close
        },
        inVehicle = {
            open = {
                dict = "cellphone@in_car@ds",
                anim = "cellphone_text_in",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            },
            base = {
                dict = "cellphone@in_car@ds",
                anim = "cellphone_text_read_base",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY,
                blendInSpeed = 1000.0
            },
            close = {
                dict = "cellphone@in_car@ds",
                anim = "cellphone_text_out",
                flag = rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            }
        },
    },
    call = {
        onFoot = {
            open = {
                dict = "cellphone@",
                anim = "cellphone_call_in",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            },
            base = {
                dict = "cellphone@",
                anim = "cellphone_call_listen_base",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY,
            },
            close = {
                dict = "cellphone@",
                anim = "cellphone_call_out",
                flag = rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            }
        },
        inVehicle = {
            open = {
                dict = "cellphone@in_car@ds",
                anim = "cellphone_call_in",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            },
            base = {
                dict = "cellphone@in_car@ds",
                anim = "cellphone_call_listen_base",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY,
            },
            close = {
                dict = "cellphone@in_car@ds",
                anim = "cellphone_call_out",
                flag = rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            }
        },
    },
    camera = {
        onFoot = {
            open = {
                dict = "cellphone@self",
                anim = "selfie_in",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            },
            base = {
                dict = "cellphone@self",
                anim = "selfie",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY,
                blendInSpeed = 1000.0,
                blendOutSpeed = -1000.0,
            },
            close = {
                dict = "cellphone@self",
                anim = "selfie_out",
                flag = rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            }
        },
        inVehicle = {
            open = {
                dict = "cellphone@self",
                anim = "selfie_in",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            },
            base = {
                dict = "cellphone@self",
                anim = "selfie",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY,
            },
            close = {
                dict = "cellphone@self",
                anim = "selfie_out",
                flag = rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            }
        },
    }
}

PhoneAnimations["two handed"] = {
    default = {
        onFoot = {
            open = {
                dict = "amb@code_human_wander_texting@male@enter",
                anim = "enter",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            },
            base = {
                dict = "amb@code_human_wander_texting@male@base",
                anim = "static",
                flag = rageE.AF.LOOPING | rageE.AF.UPPERBODY | rageE.AF.SECONDARY,
                blendInSpeed = 8.0,
            },
            close = {
                dict = "amb@code_human_wander_texting@male@exit",
                anim = "exit",
                flag = rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            }
        },
        inVehicle = {
            open = {
                dict = "cellphone@in_car@ds",
                anim = "cellphone_text_in",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            },
            base = {
                dict = "cellphone@in_car@ds",
                anim = "cellphone_text_read_base",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY,
                blendInSpeed = 1000.0
            },
            close = {
                dict = "cellphone@in_car@ds",
                anim = "cellphone_text_out",
                flag = rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            }
        },
    },
    call = {
        onFoot = {
            open = {
                dict = "cellphone@",
                anim = "cellphone_call_in",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            },
            base = {
                dict = "cellphone@",
                anim = "cellphone_call_listen_base",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY,
            },
            close = {
                dict = "cellphone@",
                anim = "cellphone_call_out",
                flag = rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            }
        },
        inVehicle = {
            open = {
                dict = "cellphone@in_car@ds",
                anim = "cellphone_call_in",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            },
            base = {
                dict = "cellphone@in_car@ds",
                anim = "cellphone_call_listen_base",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY,
            },
            close = {
                dict = "cellphone@in_car@ds",
                anim = "cellphone_call_out",
                flag = rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            }
        },
    },
    camera = {
        onFoot = {
            open = {
                dict = "cellphone@self",
                anim = "selfie_in",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            },
            base = {
                dict = "cellphone@self",
                anim = "selfie_in",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY,
                blendInSpeed = 1000.0,
                blendOutSpeed = -1000.0,
            },
            close = {
                dict = "cellphone@self",
                anim = "selfie_out",
                flag = rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            }
        },
        inVehicle = {
            open = {
                dict = "cellphone@self",
                anim = "selfie_in",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            },
            base = {
                dict = "cellphone@self",
                anim = "selfie",
                flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY,
            },
            close = {
                dict = "cellphone@self",
                anim = "selfie_out",
                flag = rageE.AF.UPPERBODY | rageE.AF.SECONDARY
            }
        },
    }
}

local function phoneTransitions(dict)
    return {
        default = {
            call = { dict = dict, anim = "cellphone_text_to_call", flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY },
            camera = { dict = "cellphone@self", anim = "selfie_in_from_text", flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY }
        },
        call = {
            default = { dict = dict, anim = "cellphone_call_to_text", flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY }
        },
        camera = {
            default = { dict = "cellphone@self", anim = "selfie_out_to_text", flag = rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY }
        }
    }
end

PhoneTransitions["default"] = {
    onFoot = {},
    inVehicle = phoneTransitions("cellphone@in_car@ds")
}

PhoneTransitions["two handed"] = {
    onFoot = {},
    inVehicle = phoneTransitions("cellphone@in_car@ds")
}
