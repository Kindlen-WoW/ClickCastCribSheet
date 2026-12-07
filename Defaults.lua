-- Click Cast Crib Sheet: Blizzard's default key bindings for WoW Forever.
-- The game does not tell addons its defaults, so they are written here by hand (classic defaults).
-- This list is a best guess. A player can fix a wrong entry in game: right-click the row on the
-- Keybinding tab and it is saved in db.myDefaults. Commands missing here count as "no default key".
local _, ns = ...

local D = {
    -- Movement
    MOVEFORWARD = { "W", "UP" },
    MOVEBACKWARD = { "S", "DOWN" },
    TURNLEFT = { "A", "LEFT" },
    TURNRIGHT = { "D", "RIGHT" },
    STRAFELEFT = { "Q" },
    STRAFERIGHT = { "E" },
    JUMP = { "SPACE" },
    SITORSTAND = { "X" },
    TOGGLESHEATH = { "Z" },
    TOGGLEAUTORUN = { "NUMLOCK", "BUTTON4" },
    TOGGLERUN = { "NUMPADDIVIDE" },
    PITCHUP = { "INSERT" },
    PITCHDOWN = { "DELETE" },

    -- Action bars
    ACTIONBUTTON1 = { "1" }, ACTIONBUTTON2 = { "2" }, ACTIONBUTTON3 = { "3" }, ACTIONBUTTON4 = { "4" },
    ACTIONBUTTON5 = { "5" }, ACTIONBUTTON6 = { "6" }, ACTIONBUTTON7 = { "7" }, ACTIONBUTTON8 = { "8" },
    ACTIONBUTTON9 = { "9" }, ACTIONBUTTON10 = { "0" }, ACTIONBUTTON11 = { "-" }, ACTIONBUTTON12 = { "=" },
    ACTIONPAGE1 = { "SHIFT-1" }, ACTIONPAGE2 = { "SHIFT-2" }, ACTIONPAGE3 = { "SHIFT-3" },
    ACTIONPAGE4 = { "SHIFT-4" }, ACTIONPAGE5 = { "SHIFT-5" }, ACTIONPAGE6 = { "SHIFT-6" },
    PREVIOUSACTIONPAGE = { "SHIFT-MOUSEWHEELUP", "SHIFT-UP" },
    NEXTACTIONPAGE = { "SHIFT-MOUSEWHEELDOWN", "SHIFT-DOWN" },

    -- Targeting
    TARGETNEARESTENEMY = { "TAB" },
    TARGETPREVIOUSENEMY = { "SHIFT-TAB" },
    TARGETNEARESTFRIEND = { "CTRL-TAB" },
    TARGETPREVIOUSFRIEND = { "CTRL-SHIFT-TAB" },
    TARGETSELF = { "F1" },
    TARGETPARTYMEMBER1 = { "F2" }, TARGETPARTYMEMBER2 = { "F3" },
    TARGETPARTYMEMBER3 = { "F4" }, TARGETPARTYMEMBER4 = { "F5" },
    TARGETPET = { "SHIFT-F1" },
    TARGETPARTYPET1 = { "SHIFT-F2" }, TARGETPARTYPET2 = { "SHIFT-F3" },
    TARGETPARTYPET3 = { "SHIFT-F4" }, TARGETPARTYPET4 = { "SHIFT-F5" },
    ASSISTTARGET = { "F" },
    TARGETLASTHOSTILE = { "G" },
    ATTACKTARGET = { "T" },
    NAMEPLATES = { "V" },
    FRIENDNAMEPLATES = { "SHIFT-V" },
    ALLNAMEPLATES = { "CTRL-V" },

    -- Chat
    OPENCHAT = { "ENTER" },
    OPENCHATSLASH = { "/" },
    REPLY = { "R" },
    REPLY2 = { "SHIFT-R" },
    CHATPAGEUP = { "PAGEUP" },
    CHATPAGEDOWN = { "PAGEDOWN" },
    CHATBOTTOM = { "SHIFT-PAGEDOWN" },

    -- Interface panels
    TOGGLEGAMEMENU = { "ESCAPE" },
    TOGGLEBACKPACK = { "F12" },
    OPENALLBAGS = { "B" },
    TOGGLEBAG1 = { "F11" }, TOGGLEBAG2 = { "F10" }, TOGGLEBAG3 = { "F9" }, TOGGLEBAG4 = { "F8" },
    TOGGLECHARACTER0 = { "C" },
    TOGGLECHARACTER1 = { "K" },
    TOGGLECHARACTER2 = { "U" },
    TOGGLESPELLBOOK = { "P" },
    TOGGLEPETBOOK = { "SHIFT-P" },
    TOGGLETALENTS = { "N" },
    TOGGLEQUESTLOG = { "L" },
    TOGGLESOCIAL = { "O" },
    TOGGLEWORLDMAP = { "M" },
    TOGGLEBATTLEFIELDMINIMAP = { "SHIFT-M" },
    TOGGLEUI = { "ALT-Z" },

    -- Camera
    CAMERAZOOMIN = { "MOUSEWHEELUP" },
    CAMERAZOOMOUT = { "MOUSEWHEELDOWN" },
    NEXTVIEW = { "END" },
    PREVVIEW = { "HOME" },
    MINIMAPZOOMIN = { "NUMPADPLUS" },
    MINIMAPZOOMOUT = { "NUMPADMINUS" },

    -- Misc
    SCREENSHOT = { "PRINTSCREEN" },
    TOGGLEFPS = { "CTRL-R" },
    MASTERVOLUMEUP = { "CTRL-=" },
    MASTERVOLUMEDOWN = { "CTRL--" },
    TOGGLEMUSIC = { "CTRL-M" },
    TOGGLESOUND = { "CTRL-S" },
}

-- Stance and pet bars both default to Ctrl-1 .. Ctrl-0.
for i = 1, 10 do
    local key = "CTRL-" .. (i % 10)
    D["SHAPESHIFTBUTTON" .. i] = { key }
    D["BONUSACTIONBUTTON" .. i] = { key }
end

ns.DEFAULT_BINDINGS = D
