--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

CanCallSocieties = {
    All = IS_PROJECT_ATTRIBUTE('wl') or CHECK_SERVER_ID('unity_legacy'),
    SpecificSchemas = {}
}

Debug = false

Logs = {
    Enabled = false,
    Service = "discord",
    Avatar = false,
    Dataset = "default",
    Actions = {
        Calls = true,
        Messages = true,
        InstaPic = true,
        Birdy = true,
        YellowPages = true,
        Marketplace = true,
        Mail = true,
        Wallet = true,
        DarkChat = true,
        Services = true,
        Crypto = true,
        Trendy = true,
        Uploads = true
    }
}

DatabaseChecker = {
    Enabled = true,
    AutoFix = false
}

PhoneNumberState = true

Framework = "standalone"
CustomFramework = true
QBMailEvent = false
QBOldJobMethod = false

Item = {
    Require = true,
    Name = "iphone",
    Unique = true,
    Inventory = "seed_inv"
}

ServerSideSpawn = false

PhoneModel = `prop_player_phone_01`
LandscapeRotation = vector3(0.0, 90.0, 0.0)
LandscapeOffset = vector3(-0.03, 0.0, -0.02)
AnimationStyle = "default"

DisableOpenNUI = true

LiveTray = true
SetupScreen = true
AppDownloadTime = 2000

AutoDisableSparkAccounts = true
AutoDeleteNotifications = 48
MaxNotifications = 20
NotificationsUpdateZIndex = true
DisabledNotifications = (CHECK_SERVER_ID('hurricane') or CHECK_SERVER_ID('hurricane_fa')) and {} or { "DarkChat" }

AutoJoinDarkChat = {}

WhitelistApps = {}
BlacklistApps = {}

ChangePassword = {
    ["Trendy"] = true,
    ["InstaPic"] = true,
    ["Birdy"] = true,
    ["DarkChat"] = true,
    ["Mail"] = true,
}

DeleteAccount = {
    ["Trendy"] = false,
    ["InstaPic"] = false,
    ["Birdy"] = false,
    ["DarkChat"] = false,
    ["Mail"] = false,
    ["Spark"] = false,
}

Companies = {
    Enabled = true,
    MessageOffline = false,
    DefaultCallsDisabled = false,
    AllowAnonymous = false,
    SeeEmployees = "employees",
    DeleteConversations = true,
    AllowNoService = false,
    Search = true,
    Services = {},
    Contacts = {},
    Management = {
        Enabled = true,
        Duty = false,
        Deposit = false,
        Withdraw = false,
        Hire = false,
        Fire = false,
        Promote = false,
    }
}

QuickServices = {
    {
        Id = "police", Label = "Police", Icon = "./assets/img/services/police.svg",
        Schemas = { "police" }, LawEnforcement = true,
        Keywords = { "lspd", "bcso", "flic", "17" },
        CanCall = true, CanMessage = true, CanGps = true,
    },
    {
        Id = "secours", Label = "Secours", Icon = "./assets/img/services/secours.svg",
        Schemas = { "ambulance" },
        Keywords = { "ems", "samu", "médecin", "hôpital", "15" },
        CanCall = true, CanMessage = true, CanGps = true,
    },
    {
        Id = "taxi", Label = "Taxi", Icon = "./assets/img/services/taxi.svg",
        Schemas = { "taxi" },
        Keywords = { "course", "chauffeur" },
        CanCall = true, CanMessage = true, CanGps = true,
    },
    {
        Id = "mecano", Label = "Mécano", Icon = "./assets/img/services/mecano.svg",
        Schemas = { "mechanic" },
        Keywords = { "garage", "dépanneuse", "réparation" },
        CanCall = true, CanMessage = true, CanGps = true,
    },
}

CustomApps = {}

Valet = {
    Enabled = false,
    VehicleTypes = { "car", "vehicle" },
    Price = 100,
    Model = `S_M_Y_XMech_01`,
    Drive = true,
    DisableDamages = false,
    FixTakeOut = false
}

HouseScript = "none"

Voice = {
    CallEffects = false,
    SpatialAudio = true,
    SpatialAudioSubmixes = 1,
    System = "seed",
    NearbyCalls = true,
    SpeakerVolume = 0.4,
    HearNearby = CHECK_SERVER_ID('hurricane'),
    RecordNearby = CHECK_SERVER_ID('hurricane'),
    WaitUntilNotTalking = false
}

Sound = {
    System = "nui",
    Sync = true,
    Volume = {
        Multiplier = 1.0,
        Static = false,
        Min = 0.0,
        Max = 1.0
    },
    MaxDistance = 30.0,
    Ringtones = {
        ["default"] = { name = "default" },
        ["apex"] = { name = "apex" },
        ["harp"] = { name = "harp" },
        ["radar"] = { name = "radar" },
        ["sencha"] = { name = "sencha" },
        ["silk"] = { name = "silk" },
        ["summit"] = { name = "summit" },
    },
    Notifications = {
        ["default"] = { name = "default" },
    },
    AppNotifications = {}
}

CellTowers = {
    Enabled = false,
    Debug = false,
    MinService = 0,
    Range = {
        [4] = 250.0,
        [3] = 500.0,
        [2] = 750.0,
        [1] = 1500.0,
    }
}

Locations = {}

MapTiles = "https://assets.loaf-scripts.com/map-tiles/gtav"

DateLocale = "fr-FR"
DateFormat = "auto"

FrameColor = "#3c3c3d"
AllowFrameColorChange = true

PhoneNumber = {
    Format = "{3}-{4}",
    Length = 7,
    Prefixes = { "" }
}

Battery = {
    Enabled = true,
    Simulate = false,
    ServerSync = false,
    ChargeInterval = { 5, 10 },
    DischargeInterval = { 50, 60 },
    DischargeWhenInactiveInterval = { 80, 120 },
    DischargeWhenInactive = true
}

CurrencyFormat = "$%s"
MaxTransferAmount = 1000000
TransferOffline = false

TransferLimits = {
    Daily = CHECK_SERVER_ID('hurricane') and 5000 or false,
    Weekly = false
}

EnableMessagePay = true
EnableVoiceMessages = true
EnableGIFs = true
GIFsFilter = "low"

CityName = "Los Santos"
RealTime = true
CustomTime = false

EmailDomain = "umail.com"
AutoCreateEmail = false
DeleteMail = true
ConvertMailToMarkdown = false

DeleteMessages = true
GroupMessageMemberLimit = CHECK_SERVER_ID('hurricane') and 15 or 30

SyncFlash = false
EndLiveClose = false

AllowExternal = {
    Gallery = true,
    Birdy = false,
    InstaPic = false,
    Spark = false,
    Trendy = false,
    Pages = false,
    Marketplace = false,
    Mail = false,
    Messages = false,
    Other = false,
}

ExternalBlacklistedHostnames = {}
ExternalBlacklistedDomains = {
    "imgur.com",
    "discord.com",
    "discordapp.com",
}
ExternalWhitelistedHostnames = {}
ExternalWhitelistedDomains = {}

UploadWhitelistedHostnames = {}
UploadWhitelistedDomains = {
    "fivemanage.com",
    "fmapi.net",
    "fmfile.com"
}

NameFilter = ".+"

MinimalTimeForPost = {
    Enabled = true,
    Apps = {
        ["Birdy"] = 2 * 60 * 60 * 1000,
        ["InstaPic"] = 2 * 60 * 60 * 1000,
        ["InstaStory"] = 2 * 60 * 60 * 1000,
        ["InstaLive"] = 2 * 60 * 60 * 1000,
        ["MarketPlace"] = 2 * 60 * 60 * 1000,
        ["Pages"] = 2 * 60 * 60 * 1000,
        ["DarkChat"] = 2 * 60 * 60 * 1000,
    }
}

WordBlacklist = {
    Enabled = true,
    Apps = {
        Birdy = true,
        InstaPic = true,
        Trendy = true,
        Spark = true,
        PicChat = true,
        Messages = true,
        Pages = true,
        Marketplace = true,
        DarkChat = true,
        Mail = true,
        Other = true,
    },
    Words = {
        "irl",
        "cheat",
        "eulen",
        "susano",
        "keyser",
        "hx",
        "redengine",
        "%.gg",
        "gg/",
        "tz",
        "shopv2",
        "tz",
    }
}

AutoFollow = {
    Enabled = true,
    Birdy = {
        Enabled = true,
        Accounts = { 'john.doe' }
    },
    InstaPic = {
        Enabled = true,
        Accounts = { 'john.doe' }
    },
    Trendy = {
        Enabled = true,
        Accounts = {}
    }
}

AutoBackup = false

Post = {
    Birdy = true,
    InstaPic = true,
    Accounts = {
        Birdy = {
            Username = "Birdy",
        },
        InstaPic = {
            Username = "InstaPic",
        }
    }
}

BirdyTrending = {
    Enabled = true,
    Reset = 7 * 24
}

BirdyNotifications = false
InstaPicLiveNotifications = false

PromoteBirdy = {
    Enabled = true,
    Cost = 2500,
    Views = 100
}

Verified = {
    Birdy = {
        [1] = {
            color = "#1d9af0",
            label = "phone.apps.twitter.verified.label",
            description = "phone.apps.twitter.verified.description"
        },
        [2] = {
            color = "#d4a017",
            label = "phone.apps.twitter.verified_government.label",
            description = "phone.apps.twitter.verified_government.description"
        }
    }
}

UsernameFilter = {
    Regex = "[a-zA-Z0-9]+",
    LuaPattern = "^[%w]+$",
}

TrendyTTS = {
    { "English (US) - Female", "en_us_001" },
    { "English (US) - Male 1", "en_us_006" },
    { "English (US) - Male 2", "en_us_007" },
    { "English (US) - Male 3", "en_us_009" },
    { "English (US) - Male 4", "en_us_010" },

    { "English (UK) - Male 1", "en_uk_001" },
    { "English (UK) - Male 2", "en_uk_003" },

    { "English (AU) - Female", "en_au_001" },
    { "English (AU) - Male", "en_au_002" },

    { "French - Male 1", "fr_001" },
    { "French - Male 2", "fr_002" },

    { "German - Female", "de_001" },
    { "German - Male", "de_002" },

    { "Spanish - Male", "es_002" },

    { "Spanish (MX) - Male", "es_mx_002" },

    { "Portuguese (BR) - Female 2", "br_003" },
    { "Portuguese (BR) - Female 3", "br_004" },
    { "Portuguese (BR) - Male", "br_005" },

    { "Indonesian - Female", "id_001" },

    { "Japanese - Female 1", "jp_001" },
    { "Japanese - Female 2", "jp_003" },
    { "Japanese - Female 3", "jp_005" },
    { "Japanese - Male", "jp_006" },

    { "Korean - Male 1", "kr_002" },
    { "Korean - Male 2", "kr_004" },
    { "Korean - Female", "kr_003" },

    { "Ghostface (Scream)", "en_us_ghostface" },
    { "Chewbacca (Star Wars)", "en_us_chewbacca" },
    { "C3PO (Star Wars)", "en_us_c3po" },
    { "Stitch (Lilo & Stitch)", "en_us_stitch" },
    { "Stormtrooper (Star Wars)", "en_us_stormtrooper" },
    { "Rocket (Guardians of the Galaxy)", "en_us_rocket" },

    { "Singing - Alto", "en_female_f08_salut_damour" },
    { "Singing - Tenor", "en_male_m03_lobby" },
    { "Singing - Sunshine Soon", "en_male_m03_sunshine_soon" },
    { "Singing - Warmy Breeze", "en_female_f08_warmy_breeze" },
    { "Singing - Glorious", "en_female_ht_f08_glorious" },
    { "Singing - It Goes Up", "en_male_sing_funny_it_goes_up" },
    { "Singing - Chipmunk", "en_male_m2_xhxs_m03_silly" },
    { "Singing - Dramatic", "en_female_ht_f08_wonderful_world" }
}

Pages = {
    Cost = 0,
    RateLimit = 0,
    MaxPosts = 10,
    DeleteOld = false
}

Marketplace = {
    Cost = 0,
    RateLimit = 0,
    MaxPosts = 10,
    DeleteOld = false
}

DarkChat = {
    LivePush = false
}

PicChat = {
    DeleteAccount = true,
    ChangePassword = true,
    Units = "metric",
    LiveLocation = {
        Enabled = true,
        Interval = 60000,
        RequireItem = true
    }
}

DynamicWebRTC = {
    Enabled = false,
    Service = "cloudflare",
    RemoveStun = false
}

VideoStream = {
    RealtimeSFU = false
}

Crypto = {
    Enabled = false,
    Refund = false,
    UpdateInterval = 5,
    Coins = {
        ["sdc"] = {
            name = "Seed Coin",
            icon = "./assets/img/icons/crypto/coins/sdc.webp",
            initialValue = 50.0,
            changes = {
                { weight = 500, change = { 0.0, 2.0 } },
                { weight = 490, change = { -2.0, -0.0 } },
                { weight = 5, change = { 5.0, 15.0 } },
                { weight = 5, change = { -15.0, -5.0 } }
            },
            permissions = {
                buy = true,
                sell = true,
                transfer = true
            }
        }
    },
    QBit = false,
    Limits = {
        Buy = 1000000,
        Sell = 1000000
    }
}

Browser = {
    CX = false,
    DefaultBookmarks = {},
    WhitelistedDomains = {},
    BlacklistedDomains = {}
}

KeyBinds = {
    Open = {
        Command = "phone",
        Bind = "F1",
        Description = "phone_bind_open"
    },
    Focus = {
        Command = "togglePhoneFocus"
    },
    StopSounds = {
        Command = "stopSounds",
        Bind = false,
        Description = "phone_bind_stop_sounds"
    },

    FlipCamera = {
        Command = "flipCam",
        Bind = "UP",
        Description = "flip_phone_camera"
    },
    TakePhoto = {
        Command = "takePhoto",
        Bind = "RETURN",
        Description = "phone_bind_take_photo"
    },
    ToggleFlash = {
        Command = "toggleCameraFlash2",
        Bind = "F",
        Description = "phone_bind_toggle_flash"
    },
    LeftMode = {
        Command = "leftMode",
        Bind = "LEFT",
        Description = "phone_bind_previous_mode"
    },
    RightMode = {
        Command = "rightMode",
        Bind = "RIGHT",
        Description = "phone_bind_next_mode"
    },
    RollLeft = {
        Command = "cameraRollLeft2",
        Bind = "Q",
        Description = "phone_bind_roll_left"
    },
    RollRight = {
        Command = "cameraRollRight2",
        Bind = "E",
        Description = "phone_bind_roll_right"
    },
    LevelCamera = {
        Command = "cameraLevel",
        Bind = "DOWN",
        Description = "phone_bind_level_camera"
    },
    ExitFullscreen = {
        Command = "cameraExitFullscreen",
        Bind = "DELETE",
        SecondaryBind = "BACK",
        Description = "phone_bind_exit_fullscreen"
    },
    FreezeCamera = {
        Command = "cameraFreeze",
        Bind = "X",
        Description = "phone_bind_freeze_camera"
    },
    PreviousPose = {
        Command = "selfiePosePrevious",
        Bind = "Z",
        Description = "phone_bind_previous_pose"
    },
    NextPose = {
        Command = "selfiePoseNext",
        Bind = "C",
        Description = "phone_bind_next_pose"
    },
    PreviousExpression = {
        Command = "selfiePreviousExpression",
        Bind = "Z",
        Shift = true,
        Description = "phone_bind_previous_expression"
    },
    NextExpression = {
        Command = "selfieNextExpression",
        Bind = "C",
        Shift = true,
        Description = "phone_bind_next_expression"
    },

    AnswerCall = {
        Command = "answerCall",
        Bind = "RETURN",
        Description = "phone_bind_answer_call"
    },
    DeclineCall = {
        Command = "declineCall",
        Bind = "BACK",
        Description = "phone_bind_decline_call"
    },
    UnlockPhone = {
        Bind = "SPACE",
        Description = "Open your phone",
    },
}

KeepInput = true
DisableFocusTalking = false

Camera = {
    ShowTip = true,
    Roll = true,
    AllowRunning = true,
    MaxFOV = 60.0,
    DefaultFOV = 60.0,
    MinFOV = 10.0,
    MaxLookUp = 80.0,
    MaxLookDown = -80.0,

    Vehicle = {
        Zoom = true,
        MaxFOV = 80.0,
        DefaultFOV = 60.0,
        MinFOV = 10.0,
        MaxLookUp = 50.0,
        MaxLookDown = -30.0,
        MaxLeftRight = 120.0,
        MinLeftRight = -120.0
    },

    Selfie = {
        Offset = vector3(0.05, 0.55, 0.6),
        Rotation = vector3(10.0, 0.0, -180.0),
        MaxFov = 90.0,
        DefaultFov = 60.0,
        MinFov = 50.0
    },

    Freeze = {
        Enabled = false,
        MaxDistance = 10.0,
        MaxTime = 60
    }
}

UploadMethod = {
    Video = "Fivemanage",
    Image = "Fivemanage",
    Audio = "Fivemanage"
}

Video = {
    VariableBitrate = true,
    Bitrate = 400,
    AudioBitrate = 128,
    FrameRate = 24,
    MaxSize = 25,
    MaxDuration = 60
}

Image = {
    Mime = "image/webp",
    Quality = 0.95
}
