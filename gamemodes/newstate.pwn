
#include <a_samp>
#include <a_mysql>
// NEW STATE ROLEPLAY - PART 1/13
// Core settings, database startup, player data and base callbacks.
// SA-MP 0.3.7-R2 / MySQL R41-4
// Set these database values using your Ultra-H panel.
#define MYSQL_HOST              "127.0.0.1"
#define MYSQL_USER              "YOUR_DATABASE_USERNAME"
#define MYSQL_PASSWORD          "YOUR_DATABASE_PASSWORD"
#define MYSQL_DATABASE          "YOUR_DATABASE_NAME"
#define MYSQL_PORT              3306
#define SERVER_NAME             "NEW STATE RP"
#define SERVER_VERSION          "1.0.0"
#define STARTING_MONEY          5000
#define STARTING_BANK_MONEY     10000
#define STARTING_SKIN           23
#define MAX_LOGIN_ATTEMPTS      3
#define MIN_PASSWORD_LENGTH    6
#define MAX_PASSWORD_LENGTH    64
#define SPAWN_X                 1481.0
#define SPAWN_Y                -1771.0
#define SPAWN_Z                   18.8
#define SPAWN_ANGLE                0.0
#define DIALOG_REGISTER         1000
#define DIALOG_LOGIN            1001
#define COLOR_WHITE             0xFFFFFFFF
#define COLOR_RED               0xFF3333FF
#define COLOR_GREEN             0x33CC66FF
#define COLOR_BLUE              0x3399FFFF
#define COLOR_YELLOW            0xFFFF00FF
#define COLOR_ORANGE            0xFF9900FF
#define COLOR_GREY              0xAAAAAAFF
#define COLOR_PURPLE            0xCC66FFFF
// Database and server state.
new MySQL:g_SQL = MYSQL_INVALID_HANDLE;
new bool:ServerDatabaseReady;
new bool:ServerShuttingDown;
new ServerPlayersOnline;
// All persistent player fields used by later parts are declared here.
enum E_PLAYER_DATA
{
    bool:pLoggedIn,
    bool:pRegistered,
    pDatabaseID,
    pName[MAX_PLAYER_NAME + 1],
    pPasswordHash[65],
    pSalt[17],
    pLevel,
    pExperience,
    pMoney,
    pBankMoney,
    pAdmin,
    pHelper,
    pFaction,
    pFactionRank,
    pJob,
    pJobRank,
    pSkin,
    pAge,
    pGender,
    pWantedLevel,
    pJailTime,
    pHunger,
    pThirst,
    pPhoneNumber,
    pKills,
    pDeaths,
    pPayday,
    pPlayedSeconds,
    Float:pHealth,
    Float:pArmour,
    Float:pPosX,
    Float:pPosY,
    Float:pPosZ,
    Float:pPosA,
    pInterior,
    pVirtualWorld
};
new PlayerInfo[MAX_PLAYERS][E_PLAYER_DATA];
// Temporary session data.
new PlayerLoginAttempts[MAX_PLAYERS];
new PlayerAccountLoaded[MAX_PLAYERS];
new PlayerLastActivity[MAX_PLAYERS];
// These functions are supplied by later parts.
forward StartAccountCheck(playerid);
forward SavePlayerAccount(playerid);
public OnGameModeInit()
{
    ServerPlayersOnline = 0;
    ServerDatabaseReady = false;
    ServerShuttingDown = false;
    SetGameModeText("New State RP");
    SetWorldTime(12);
    SetWeather(10);
    SetGravity(0.008);
    UsePlayerPedAnims();
    ShowPlayerMarkers(PLAYER_MARKERS_MODE_GLOBAL);
    ShowNameTags(true);
    DisableInteriorEnterExits();
    AddPlayerClass(STARTING_SKIN, SPAWN_X, SPAWN_Y, SPAWN_Z, SPAWN_ANGLE, 0, 0, 0, 0, 0, 0);
    print("==============================================");
    print("          NEW STATE ROLEPLAY");
    print("==============================================");
    print("[SERVER] Loading core systems...");
    print("[MYSQL] Connecting to database...");
    g_SQL = mysql_connect(MYSQL_HOST, MYSQL_USER, MYSQL_PASSWORD, MYSQL_DATABASE, MYSQL_PORT);
    if (g_SQL == MYSQL_INVALID_HANDLE)
    {
        print("[MYSQL] ERROR: Connection failed.");
        ServerDatabaseReady = false;
    }
    else
    {
        print("[MYSQL] Database connection successful.");
        ServerDatabaseReady = true;
    }
    print("[SERVER] Core system loaded.");
    print("==============================================");
    return 1;
}
public OnGameModeExit()
{
    ServerShuttingDown = true;
    for (new playerid = 0; playerid < MAX_PLAYERS; playerid++)
    {
        if (IsPlayerConnected(playerid) && PlayerInfo[playerid][pLoggedIn])
        {
            SavePlayerAccount(playerid);
        }
    }
    if (g_SQL != MYSQL_INVALID_HANDLE)
    {
        mysql_close(g_SQL);
        g_SQL = MYSQL_INVALID_HANDLE;
    }
    print("[SERVER] NEW STATE RP stopped.");
    return 1;
}
public OnPlayerConnect(playerid)
{
    ResetPlayerVariables(playerid);
    ServerPlayersOnline++;
    GetPlayerName(playerid, PlayerInfo[playerid][pName], MAX_PLAYER_NAME + 1);
    TogglePlayerSpectating(playerid, true);
    SetPlayerColor(playerid, COLOR_WHITE);
    SendClientMessage(playerid, COLOR_BLUE, "==============================================");
    SendClientMessage(playerid, COLOR_WHITE, "Welcome to NEW STATE RP!");
    SendClientMessage(playerid, COLOR_YELLOW, "Please wait while your account is checked.");
    SendClientMessage(playerid, COLOR_BLUE, "==============================================");
    if (!ServerDatabaseReady || g_SQL == MYSQL_INVALID_HANDLE)
    {
        SendClientMessage(playerid, COLOR_RED, "[DATABASE] Account service is unavailable. Try again later.");
        Kick(playerid);
        return 1;
    }
    StartAccountCheck(playerid);
    return 1;
}
public OnPlayerDisconnect(playerid, reason)
{
    if (PlayerInfo[playerid][pLoggedIn])
    {
        SavePlayerAccount(playerid);
    }
    if (ServerPlayersOnline > 0) ServerPlayersOnline--;
    ResetPlayerVariables(playerid);
    return 1;
}
stock ResetPlayerVariables(playerid)
{
    PlayerInfo[playerid][pLoggedIn] = false;
    PlayerInfo[playerid][pRegistered] = false;
    PlayerInfo[playerid][pDatabaseID] = 0;
    PlayerInfo[playerid][pName][0] = EOS;
    PlayerInfo[playerid][pPasswordHash][0] = EOS;
    PlayerInfo[playerid][pSalt][0] = EOS;
    PlayerInfo[playerid][pLevel] = 1;
    PlayerInfo[playerid][pExperience] = 0;
    PlayerInfo[playerid][pMoney] = STARTING_MONEY;
    PlayerInfo[playerid][pBankMoney] = STARTING_BANK_MONEY;
    PlayerInfo[playerid][pAdmin] = 0;
    PlayerInfo[playerid][pHelper] = 0;
    PlayerInfo[playerid][pFaction] = 0;
    PlayerInfo[playerid][pFactionRank] = 0;
    PlayerInfo[playerid][pJob] = 0;
    PlayerInfo[playerid][pJobRank] = 0;
    PlayerInfo[playerid][pSkin] = STARTING_SKIN;
    PlayerInfo[playerid][pAge] = 18;
    PlayerInfo[playerid][pGender] = 0;
    PlayerInfo[playerid][pWantedLevel] = 0;
    PlayerInfo[playerid][pJailTime] = 0;
    PlayerInfo[playerid][pHunger] = 100;
    PlayerInfo[playerid][pThirst] = 100;
    PlayerInfo[playerid][pPhoneNumber] = 0;
    PlayerInfo[playerid][pKills] = 0;
    PlayerInfo[playerid][pDeaths] = 0;
    PlayerInfo[playerid][pPayday] = 0;
    PlayerInfo[playerid][pPlayedSeconds] = 0;
    PlayerInfo[playerid][pHealth] = 100.0;
    PlayerInfo[playerid][pArmour] = 0.0;
    PlayerInfo[playerid][pPosX] = SPAWN_X;
    PlayerInfo[playerid][pPosY] = SPAWN_Y;
    PlayerInfo[playerid][pPosZ] = SPAWN_Z;
    PlayerInfo[playerid][pPosA] = SPAWN_ANGLE;
    PlayerInfo[playerid][pInterior] = 0;
    PlayerInfo[playerid][pVirtualWorld] = 0;
    PlayerLoginAttempts[playerid] = 0;
    PlayerAccountLoaded[playerid] = 0;
    PlayerLastActivity[playerid] = 0;
    return 1;
}
public OnPlayerRequestClass(playerid, classid)
{
    TogglePlayerSpectating(playerid, true);
    SetPlayerPos(playerid, SPAWN_X, SPAWN_Y, SPAWN_Z);
    SetPlayerFacingAngle(playerid, SPAWN_ANGLE);
    SetPlayerInterior(playerid, 0);
    SetPlayerVirtualWorld(playerid, 0);
    SetPlayerCameraPos(playerid, SPAWN_X + 5.0, SPAWN_Y + 5.0, SPAWN_Z + 3.0);
    SetPlayerCameraLookAt(playerid, SPAWN_X, SPAWN_Y, SPAWN_Z);
    return 1;
}
public OnPlayerSpawn(playerid)
{
    if (!PlayerInfo[playerid][pLoggedIn])
    {
        TogglePlayerSpectating(playerid, true);
        return 1;
    }
    SetPlayerSkin(playerid, PlayerInfo[playerid][pSkin]);
    SetPlayerInterior(playerid, PlayerInfo[playerid][pInterior]);
    SetPlayerVirtualWorld(playerid, PlayerInfo[playerid][pVirtualWorld]);
    SetPlayerPos(playerid, PlayerInfo[playerid][pPosX], PlayerInfo[playerid][pPosY], PlayerInfo[playerid][pPosZ]);
    SetPlayerFacingAngle(playerid, PlayerInfo[playerid][pPosA]);
    SetPlayerHealth(playerid, PlayerInfo[playerid][pHealth]);
    SetPlayerArmour(playerid, PlayerInfo[playerid][pArmour]);
    ResetPlayerWeapons(playerid);
    SetCameraBehindPlayer(playerid);
    return 1;
}
public OnPlayerDeath(playerid, killerid, reason)
{
    PlayerInfo[playerid][pDeaths]++;
    if (killerid != INVALID_PLAYER_ID && killerid != playerid)
    {
        PlayerInfo[killerid][pKills]++;
    }
    return 1;
}
public OnPlayerCommandText(playerid, cmdtext[])
{
    if (!PlayerInfo[playerid][pLoggedIn])
    {
        SendClientMessage(playerid, COLOR_RED,
            "You must log in before using commands.");
        return 1;
    }
    return CallLocalFunction("NewState_OnPlayerCommand", "is", playerid, cmdtext);
}
public OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    return CallLocalFunction("NewState_OnPlayerDialog", "iiiis", playerid, dialogid, response, listitem, inputtext);
}
public OnPlayerText(playerid, text[])
{
    if (!PlayerInfo[playerid][pLoggedIn])
    {
        SendClientMessage(playerid, COLOR_RED,
            "You must log in before chatting.");
        return 0;
    }
    return CallLocalFunction("NewState_OnPlayerText", "is", playerid, text);
}
stock IsPlayerLoggedIn(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS) return 0;
    if (!IsPlayerConnected(playerid)) return 0;
    return PlayerInfo[playerid][pLoggedIn];
}
stock GetPlayerAdminLevel(playerid)
{
    if (!IsPlayerLoggedIn(playerid)) return 0;
    return PlayerInfo[playerid][pAdmin];
}
stock GetPlayerFaction(playerid)
{
    if (!IsPlayerLoggedIn(playerid)) return 0;
    return PlayerInfo[playerid][pFaction];
}
stock GetPlayerJob(playerid)
{
    if (!IsPlayerLoggedIn(playerid)) return 0;
    return PlayerInfo[playerid][pJob];
}
stock GetServerPlayers()
{
    return ServerPlayersOnline;
}
// END OF PART 1
// Append Part 2 after this line. Do not replace Part 1.
 //======================================================
 // NEW STATE RP - PART 2/13
 // ACCOUNT REGISTRATION AND LOGIN
 //======================================================

#define DIALOG_REGISTER_CONFIRM 1002

new PlayerTempPassword[MAX_PLAYERS][65];

//------------------------------------------------------
// CHECK ACCOUNT
//------------------------------------------------------

stock StartAccountCheck(playerid)
{
    if (!IsPlayerConnected(playerid)) return 0;

    if (!ServerDatabaseReady || g_SQL == MYSQL_INVALID_HANDLE)
    {
        Kick(playerid);
        return 0;
    }

    new query[256];

    mysql_format(g_SQL, query, sizeof(query),
        "SELECT id FROM accounts WHERE username='%e' LIMIT 1",
        PlayerInfo[playerid][pName]);

    mysql_tquery(g_SQL, query, "OnAccountCheck", "i", playerid);

    return 1;
}

forward OnAccountCheck(playerid);

public OnAccountCheck(playerid)
{
    if (!IsPlayerConnected(playerid)) return 1;

    if (cache_num_rows() > 0)
    {
        PlayerInfo[playerid][pRegistered] = true;

        ShowPlayerDialog(playerid,
            DIALOG_LOGIN,
            DIALOG_STYLE_PASSWORD,
            "NEW STATE RP - LOGIN",
            "Welcome back!\nEnter your account password:",
            "Login",
            "Quit");
    }
    else
    {
        PlayerInfo[playerid][pRegistered] = false;

        ShowPlayerDialog(playerid,
            DIALOG_REGISTER,
            DIALOG_STYLE_PASSWORD,
            "NEW STATE RP - REGISTER",
            "Welcome to NEW STATE RP!\nCreate a password (6-64 characters):",
            "Continue",
            "Quit");
    }

    return 1;
}

//------------------------------------------------------
// GENERATE RANDOM SALT
//------------------------------------------------------

stock GenerateAccountSalt(playerid)
{
    static const characters[] =
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789";

    for (new i = 0; i < 16; i++)
    {
        PlayerInfo[playerid][pSalt][i] =
            characters[random(sizeof(characters) - 1)];
    }

    PlayerInfo[playerid][pSalt][16] = EOS;

    return 1;
}

//------------------------------------------------------
// REGISTER ACCOUNT
//------------------------------------------------------

stock RegisterPlayerAccount(playerid)
{
    if (!IsPlayerConnected(playerid)) return 0;

    new query[512];

    mysql_format(g_SQL, query, sizeof(query),
        "INSERT INTO accounts (username,password_hash,salt,money,score,admin_level,skin,pos_x,pos_y,pos_z) VALUES ('%e','%e','%e',%d,%d,%d,%d,%f,%f,%f)",
        PlayerInfo[playerid][pName],
        PlayerInfo[playerid][pPasswordHash],
        PlayerInfo[playerid][pSalt],
        STARTING_MONEY,
        1,
        0,
        STARTING_SKIN,
        SPAWN_X,
        SPAWN_Y,
        SPAWN_Z);

    mysql_tquery(g_SQL, query, "OnAccountRegistered", "i", playerid);

    return 1;
}

public OnAccountRegistered(playerid)
{
    if (!IsPlayerConnected(playerid)) return 1;

    if (cache_affected_rows() < 1)
    {
        SendClientMessage(playerid, COLOR_RED,
            "[ACCOUNT] Registration failed. Please try again.");
        Kick(playerid);
        return 1;
    }

    PlayerInfo[playerid][pRegistered] = true;

    SendClientMessage(playerid, COLOR_GREEN,
        "[ACCOUNT] Registration successful!");

    LoadPlayerAccount(playerid);

    return 1;
}

//------------------------------------------------------
// LOAD ACCOUNT
//------------------------------------------------------

stock LoadPlayerAccount(playerid)
{
    if (!IsPlayerConnected(playerid)) return 0;

    new query[256];

    mysql_format(g_SQL, query, sizeof(query),
        "SELECT * FROM accounts WHERE username='%e' LIMIT 1",
        PlayerInfo[playerid][pName]);

    mysql_tquery(g_SQL, query, "OnPlayerDataLoaded", "i", playerid);

    return 1;
}

public OnPlayerDataLoaded(playerid)
{
    if (!IsPlayerConnected(playerid)) return 1;

    if (cache_num_rows() < 1)
    {
        SendClientMessage(playerid, COLOR_RED,
            "[ACCOUNT] Account data could not be loaded.");
        Kick(playerid);
        return 1;
    }

    cache_get_value_name_int(0, "id",
        PlayerInfo[playerid][pDatabaseID]);

    cache_get_value_name_int(0, "money",
        PlayerInfo[playerid][pMoney]);

    cache_get_value_name_int(0, "score",
        PlayerInfo[playerid][pLevel]);

    cache_get_value_name_int(0, "admin_level",
        PlayerInfo[playerid][pAdmin]);

    cache_get_value_name_int(0, "skin",
        PlayerInfo[playerid][pSkin]);

    cache_get_value_name_float(0, "pos_x",
        PlayerInfo[playerid][pPosX]);

    cache_get_value_name_float(0, "pos_y",
        PlayerInfo[playerid][pPosY]);

    cache_get_value_name_float(0, "pos_z",
        PlayerInfo[playerid][pPosZ]);

    PlayerInfo[playerid][pLoggedIn] = true;
    PlayerAccountLoaded[playerid] = 1;

    ResetPlayerMoney(playerid);
    GivePlayerMoney(playerid, PlayerInfo[playerid][pMoney]);

    SendClientMessage(playerid, COLOR_GREEN,
        "You have successfully logged in!");

    SendClientMessage(playerid, COLOR_WHITE,
        "Welcome to NEW STATE RP. Use /help.");

    TogglePlayerSpectating(playerid, false);
    SpawnPlayer(playerid);

    return 1;
}

//------------------------------------------------------
// PASSWORD CHECK
//------------------------------------------------------

stock CheckPlayerPassword(playerid, const password[])
{
    if (!IsPlayerConnected(playerid)) return 0;

    new query[256];

    format(PlayerTempPassword[playerid],
        sizeof(PlayerTempPassword[]), "%s", password);

    mysql_format(g_SQL, query, sizeof(query),
        "SELECT password_hash,salt FROM accounts WHERE username='%e' LIMIT 1",
        PlayerInfo[playerid][pName]);

    mysql_tquery(g_SQL, query, "OnPlayerPasswordCheck", "i", playerid);

    return 1;
}

forward OnPlayerPasswordCheck(playerid);

public OnPlayerPasswordCheck(playerid)
{
    if (!IsPlayerConnected(playerid)) return 1;

    if (cache_num_rows() < 1)
    {
        PlayerTempPassword[playerid][0] = EOS;
        Kick(playerid);
        return 1;
    }

    new storedHash[65];
    new storedSalt[17];
    new calculatedHash[65];

    cache_get_value_name(0, "password_hash",
        storedHash, sizeof(storedHash));

    cache_get_value_name(0, "salt",
        storedSalt, sizeof(storedSalt));

    SHA256_PassHash(
        PlayerTempPassword[playerid],
        storedSalt,
        calculatedHash,
        sizeof(calculatedHash));

    PlayerTempPassword[playerid][0] = EOS;

    if (strcmp(storedHash, calculatedHash, false) != 0)
    {
        PlayerLoginAttempts[playerid]++;

        if (PlayerLoginAttempts[playerid] >= MAX_LOGIN_ATTEMPTS)
        {
            SendClientMessage(playerid, COLOR_RED,
                "[LOGIN] Too many incorrect attempts.");
            Kick(playerid);
            return 1;
        }

        ShowPlayerDialog(playerid,
            DIALOG_LOGIN,
            DIALOG_STYLE_PASSWORD,
            "NEW STATE RP - LOGIN",
            "Incorrect password!\nPlease try again:",
            "Login",
            "Quit");

        return 1;
    }

    PlayerLoginAttempts[playerid] = 0;

    LoadPlayerAccount(playerid);

    return 1;
}

//------------------------------------------------------
// ACCOUNT DIALOG HANDLER
//------------------------------------------------------

forward NewState_OnPlayerDialog(playerid, dialogid, response, listitem, inputtext[]);

public NewState_OnPlayerDialog(playerid, dialogid, response, listitem, inputtext[])
{
    if (dialogid == DIALOG_REGISTER)
    {
        if (!response)
        {
            Kick(playerid);
            return 1;
        }

        if (strlen(inputtext) < MIN_PASSWORD_LENGTH ||
            strlen(inputtext) > MAX_PASSWORD_LENGTH)
        {
            ShowPlayerDialog(playerid,
                DIALOG_REGISTER,
                DIALOG_STYLE_PASSWORD,
                "NEW STATE RP - REGISTER",
                "Password must be 6-64 characters.\nTry again:",
                "Continue",
                "Quit");
            return 1;
        }

        GenerateAccountSalt(playerid);

        SHA256_PassHash(
            inputtext,
            PlayerInfo[playerid][pSalt],
            PlayerInfo[playerid][pPasswordHash],
            sizeof(PlayerInfo[][pPasswordHash]));

        ShowPlayerDialog(playerid,
            DIALOG_REGISTER_CONFIRM,
            DIALOG_STYLE_PASSWORD,
            "CONFIRM PASSWORD",
            "Enter your password again:",
            "Register",
            "Quit");

        return 1;
    }

    if (dialogid == DIALOG_REGISTER_CONFIRM)
    {
        if (!response)
        {
            Kick(playerid);
            return 1;
        }

        new confirmHash[65];

        SHA256_PassHash(
            inputtext,
            PlayerInfo[playerid][pSalt],
            confirmHash,
            sizeof(confirmHash));

        if (strcmp(
            PlayerInfo[playerid][pPasswordHash],
            confirmHash,
            false) != 0)
        {
            SendClientMessage(playerid, COLOR_RED,
                "[REGISTER] Passwords do not match.");

            ShowPlayerDialog(playerid,
                DIALOG_REGISTER,
                DIALOG_STYLE_PASSWORD,
                "NEW STATE RP - REGISTER",
                "Create your password again:",
                "Continue",
                "Quit");

            return 1;
        }

        RegisterPlayerAccount(playerid);
        return 1;
    }

    if (dialogid == DIALOG_LOGIN)
    {
        if (!response)
        {
            Kick(playerid);
            return 1;
        }

        if (strlen(inputtext) < 1 ||
            strlen(inputtext) > MAX_PASSWORD_LENGTH)
        {
            ShowPlayerDialog(playerid,
                DIALOG_LOGIN,
                DIALOG_STYLE_PASSWORD,
                "NEW STATE RP - LOGIN",
                "Enter a valid password:",
                "Login",
                "Quit");
            return 1;
        }

        CheckPlayerPassword(playerid, inputtext);
        return 1;
    }

    return CallLocalFunction(
        "NewState_OnOtherDialog",
        "iiis",
        playerid,
        dialogid,
        response,
        inputtext);
}

//------------------------------------------------------
// END OF PART 2
//------------------------------------------------------
//======================================================
// NEW STATE RP - PART 3/13
// CHARACTER CREATION AND MANAGEMENT
//======================================================

#define DIALOG_CHAR_NAME       1100
#define DIALOG_CHAR_AGE        1101
#define DIALOG_CHAR_GENDER     1102
#define DIALOG_CHAR_SKIN       1103
#define DIALOG_CHAR_CONFIRM    1104
#define DIALOG_CHAR_INFO       1105

#define MIN_CHARACTER_AGE     18
#define MAX_CHARACTER_AGE     80

new bool:CharacterCreated[MAX_PLAYERS];
new CharacterName[MAX_PLAYERS][MAX_PLAYER_NAME + 1];

//------------------------------------------------------
// CHARACTER CREATION START
//------------------------------------------------------

stock StartCharacterCreation(playerid)
{
    if (!IsPlayerLoggedIn(playerid)) return 0;

    if (CharacterCreated[playerid])
    {
        SendClientMessage(playerid, COLOR_RED,
            "You already have a character.");
        return 0;
    }

    ShowPlayerDialog(playerid,
        DIALOG_CHAR_NAME,
        DIALOG_STYLE_INPUT,
        "NEW STATE RP - CHARACTER",
        "Enter your character name:",
        "Continue",
        "Cancel");

    return 1;
}

//------------------------------------------------------
// CHARACTER NAME
//------------------------------------------------------

stock ShowCharacterAgeDialog(playerid)
{
    ShowPlayerDialog(playerid,
        DIALOG_CHAR_AGE,
        DIALOG_STYLE_INPUT,
        "CHARACTER AGE",
        "Enter your character age (18-80):",
        "Continue",
        "Back");

    return 1;
}

//------------------------------------------------------
// CHARACTER GENDER
//------------------------------------------------------

stock ShowCharacterGenderDialog(playerid)
{
    ShowPlayerDialog(playerid,
        DIALOG_CHAR_GENDER,
        DIALOG_STYLE_LIST,
        "CHARACTER GENDER",
        "Male\nFemale",
        "Select",
        "Back");

    return 1;
}

//------------------------------------------------------
// CHARACTER SKIN
//------------------------------------------------------

stock ShowCharacterSkinDialog(playerid)
{
    ShowPlayerDialog(playerid,
        DIALOG_CHAR_SKIN,
        DIALOG_STYLE_INPUT,
        "CHARACTER APPEARANCE",
        "Enter a valid skin ID (0-311):",
        "Continue",
        "Back");

    return 1;
}

//------------------------------------------------------
// CHARACTER CONFIRMATION
//------------------------------------------------------

stock ShowCharacterConfirmation(playerid)
{
    new message[256];

    format(message, sizeof(message),
        "Name: %s\nAge: %d\nGender: %s\nSkin: %d\n\nCreate this character?",
        CharacterName[playerid],
        PlayerInfo[playerid][pAge],
        PlayerInfo[playerid][pGender] == 1 ? "Male" : "Female",
        PlayerInfo[playerid][pSkin]);

    ShowPlayerDialog(playerid,
        DIALOG_CHAR_CONFIRM,
        DIALOG_STYLE_MSGBOX,
        "CONFIRM CHARACTER",
        message,
        "Create",
        "Cancel");

    return 1;
}

//------------------------------------------------------
// COMPLETE CHARACTER
//------------------------------------------------------

stock CompleteCharacterCreation(playerid)
{
    if (!IsPlayerLoggedIn(playerid)) return 0;

    CharacterCreated[playerid] = true;

    SetPlayerSkin(playerid, PlayerInfo[playerid][pSkin]);

    PlayerInfo[playerid][pHealth] = 100.0;
    PlayerInfo[playerid][pArmour] = 0.0;

    PlayerInfo[playerid][pPosX] = SPAWN_X;
    PlayerInfo[playerid][pPosY] = SPAWN_Y;
    PlayerInfo[playerid][pPosZ] = SPAWN_Z;
    PlayerInfo[playerid][pPosA] = SPAWN_ANGLE;

    SendClientMessage(playerid, COLOR_GREEN,
        "Your character has been created!");

    SendClientMessage(playerid, COLOR_WHITE,
        "Welcome to NEW STATE RP.");

    SpawnPlayer(playerid);

    return 1;
}

//------------------------------------------------------
// CHARACTER INFORMATION
//------------------------------------------------------

stock ShowCharacterInformation(playerid)
{
    if (!IsPlayerLoggedIn(playerid)) return 0;

    new message[512];

    format(message, sizeof(message),
        "Character name: %s\nAge: %d\nGender: %s\nSkin ID: %d\nLevel: %d\nExperience: %d\nMoney: $%d\nBank: $%d",
        CharacterName[playerid],
        PlayerInfo[playerid][pAge],
        PlayerInfo[playerid][pGender] == 1 ? "Male" : "Female",
        PlayerInfo[playerid][pSkin],
        PlayerInfo[playerid][pLevel],
        PlayerInfo[playerid][pExperience],
        PlayerInfo[playerid][pMoney],
        PlayerInfo[playerid][pBankMoney]);

    ShowPlayerDialog(playerid,
        DIALOG_CHAR_INFO,
        DIALOG_STYLE_MSGBOX,
        "MY CHARACTER",
        message,
        "Close",
        "");

    return 1;
}

//------------------------------------------------------
// CHARACTER COMMAND HANDLER
//------------------------------------------------------

forward NewState_OnPlayerCommand(playerid, cmdtext[]);

public NewState_OnPlayerCommand(playerid, cmdtext[])
{
    if (!IsPlayerLoggedIn(playerid)) return 1;

    if (!strcmp(cmdtext, "/createcharacter", true))
    {
        StartCharacterCreation(playerid);
        return 1;
    }

    if (!strcmp(cmdtext, "/mycharacter", true))
    {
        if (!CharacterCreated[playerid])
        {
            SendClientMessage(playerid, COLOR_RED,
                "You have not created a character yet.");
            return 1;
        }

        ShowCharacterInformation(playerid);
        return 1;
    }

    if (!strcmp(cmdtext, "/character", true))
    {
        ShowCharacterInformation(playerid);
        return 1;
    }

    if (!strcmp(cmdtext, "/help", true))
    {
        SendClientMessage(playerid, COLOR_BLUE,
            "========== NEW STATE RP HELP ==========");

        SendClientMessage(playerid, COLOR_WHITE,
            "/createcharacter - Create your character");

        SendClientMessage(playerid, COLOR_WHITE,
            "/mycharacter - View your character");

        SendClientMessage(playerid, COLOR_WHITE,
            "/character - Character information");

        SendClientMessage(playerid, COLOR_BLUE,
            "=======================================");

        return 1;
    }

    return CallLocalFunction(
        "NewState_OnOtherCommand",
        "is",
        playerid,
        cmdtext);
}

//------------------------------------------------------
// CHARACTER DIALOG HANDLER
//------------------------------------------------------

forward NewState_OnOtherDialog(playerid, dialogid, response, inputtext[]);

public NewState_OnOtherDialog(playerid, dialogid, response, inputtext[])
{
    if (dialogid == DIALOG_CHAR_NAME)
    {
        if (!response) return 1;

        if (strlen(inputtext) < 3 ||
            strlen(inputtext) > MAX_PLAYER_NAME)
        {
            SendClientMessage(playerid, COLOR_RED,
                "Character name must be 3-24 characters.");

            StartCharacterCreation(playerid);
            return 1;
        }

        format(CharacterName[playerid],
            sizeof(CharacterName[]), "%s", inputtext);

        ShowCharacterAgeDialog(playerid);
        return 1;
    }

    if (dialogid == DIALOG_CHAR_AGE)
    {
        if (!response)
        {
            StartCharacterCreation(playerid);
            return 1;
        }

        new age = strval(inputtext);

        if (age < MIN_CHARACTER_AGE ||
            age > MAX_CHARACTER_AGE)
        {
            SendClientMessage(playerid, COLOR_RED,
                "Age must be between 18 and 80.");

            ShowCharacterAgeDialog(playerid);
            return 1;
        }

        PlayerInfo[playerid][pAge] = age;

        ShowCharacterGenderDialog(playerid);
        return 1;
    }

    if (dialogid == DIALOG_CHAR_GENDER)
    {
        if (!response)
        {
            ShowCharacterAgeDialog(playerid);
            return 1;
        }

        PlayerInfo[playerid][pGender] = listitem + 1;

        ShowCharacterSkinDialog(playerid);
        return 1;
    }

    if (dialogid == DIALOG_CHAR_SKIN)
    {
        if (!response)
        {
            ShowCharacterGenderDialog(playerid);
            return 1;
        }

        new skin = strval(inputtext);

        if (skin < 0 || skin > 311)
        {
            SendClientMessage(playerid, COLOR_RED,
                "Skin ID must be between 0 and 311.");

            ShowCharacterSkinDialog(playerid);
            return 1;
        }

        PlayerInfo[playerid][pSkin] = skin;

        ShowCharacterConfirmation(playerid);
        return 1;
    }

    if (dialogid == DIALOG_CHAR_CONFIRM)
    {
        if (!response)
        {
            StartCharacterCreation(playerid);
            return 1;
        }

        CompleteCharacterCreation(playerid);
        return 1;
    }

    if (dialogid == DIALOG_CHAR_INFO)
    {
        return 1;
    }

    return CallLocalFunction(
        "NewState_OnUnusedDialog",
        "iiis",
        playerid,
        dialogid,
        response,
        inputtext);
}

//------------------------------------------------------
// CHARACTER SESSION RESET
//------------------------------------------------------

stock ResetCharacterData(playerid)
{
    CharacterCreated[playerid] = false;
    CharacterName[playerid][0] = EOS;

    return 1;
}

//------------------------------------------------------
// CHARACTER STATUS
//------------------------------------------------------

stock IsCharacterCreated(playerid)
{
    if (!IsPlayerConnected(playerid)) return 0;

    return CharacterCreated[playerid];
}

//------------------------------------------------------
// END OF PART 3
//------------------------------------------------------
 //======================================================
 // NEW STATE RP - PART 4/13
 // ECONOMY, BANK AND MONEY MANAGEMENT
 //======================================================

#define DIALOG_BANK_MAIN       1200
#define DIALOG_BANK_DEPOSIT    1201
#define DIALOG_BANK_WITHDRAW   1202
#define DIALOG_BANK_TRANSFER   1203

#define MAX_MONEY_AMOUNT       1000000000
#define MIN_BANK_AMOUNT        1

new PlayerBankCooldown[MAX_PLAYERS];

//------------------------------------------------------
// UPDATE PLAYER CASH
//------------------------------------------------------

stock UpdatePlayerCash(playerid)
{
    ResetPlayerMoney(playerid);
    GivePlayerMoney(playerid, PlayerInfo[playerid][pMoney]);

    return 1;
}

//------------------------------------------------------
// SET PLAYER CASH
//------------------------------------------------------

stock SetPlayerCash(playerid, amount)
{
    if (!IsPlayerLoggedIn(playerid)) return 0;
    if (amount < 0 || amount > MAX_MONEY_AMOUNT) return 0;

    PlayerInfo[playerid][pMoney] = amount;

    UpdatePlayerCash(playerid);

    return 1;
}

//------------------------------------------------------
// GIVE PLAYER CASH
//------------------------------------------------------

stock GivePlayerCash(playerid, amount)
{
    if (!IsPlayerLoggedIn(playerid)) return 0;
    if (amount <= 0) return 0;

    if (PlayerInfo[playerid][pMoney] > MAX_MONEY_AMOUNT - amount)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You cannot hold more money.");
        return 0;
    }

    PlayerInfo[playerid][pMoney] += amount;

    UpdatePlayerCash(playerid);

    return 1;
}

//------------------------------------------------------
// REMOVE PLAYER CASH
//------------------------------------------------------

stock RemovePlayerCash(playerid, amount)
{
    if (!IsPlayerLoggedIn(playerid)) return 0;
    if (amount <= 0) return 0;

    if (PlayerInfo[playerid][pMoney] < amount)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You do not have enough cash.");
        return 0;
    }

    PlayerInfo[playerid][pMoney] -= amount;

    UpdatePlayerCash(playerid);

    return 1;
}

//------------------------------------------------------
// SET BANK BALANCE
//------------------------------------------------------

stock SetBankMoney(playerid, amount)
{
    if (!IsPlayerLoggedIn(playerid)) return 0;
    if (amount < 0 || amount > MAX_MONEY_AMOUNT) return 0;

    PlayerInfo[playerid][pBankMoney] = amount;

    return 1;
}

//------------------------------------------------------
// DEPOSIT MONEY
//------------------------------------------------------

stock DepositBankMoney(playerid, amount)
{
    if (!IsPlayerLoggedIn(playerid)) return 0;

    if (amount < MIN_BANK_AMOUNT)
    {
        SendClientMessage(playerid, COLOR_RED,
            "Invalid deposit amount.");
        return 0;
    }

    if (PlayerInfo[playerid][pMoney] < amount)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You do not have enough cash.");
        return 0;
    }

    if (PlayerInfo[playerid][pBankMoney] > MAX_MONEY_AMOUNT - amount)
    {
        SendClientMessage(playerid, COLOR_RED,
            "Your bank balance is too high.");
        return 0;
    }

    PlayerInfo[playerid][pMoney] -= amount;
    PlayerInfo[playerid][pBankMoney] += amount;

    UpdatePlayerCash(playerid);

    SendClientMessage(playerid, COLOR_GREEN,
        "You successfully deposited money.");

    return 1;
}

//------------------------------------------------------
// WITHDRAW MONEY
//------------------------------------------------------

stock WithdrawBankMoney(playerid, amount)
{
    if (!IsPlayerLoggedIn(playerid)) return 0;

    if (amount < MIN_BANK_AMOUNT)
    {
        SendClientMessage(playerid, COLOR_RED,
            "Invalid withdrawal amount.");
        return 0;
    }

    if (PlayerInfo[playerid][pBankMoney] < amount)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You do not have enough bank money.");
        return 0;
    }

    if (PlayerInfo[playerid][pMoney] > MAX_MONEY_AMOUNT - amount)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You cannot carry that much cash.");
        return 0;
    }

    PlayerInfo[playerid][pBankMoney] -= amount;
    PlayerInfo[playerid][pMoney] += amount;

    UpdatePlayerCash(playerid);

    SendClientMessage(playerid, COLOR_GREEN,
        "You successfully withdrew money.");

    return 1;
}

//------------------------------------------------------
// TRANSFER MONEY
//------------------------------------------------------

stock TransferBankMoney(playerid, targetid, amount)
{
    if (!IsPlayerLoggedIn(playerid)) return 0;
    if (!IsPlayerLoggedIn(targetid)) return 0;
    if (playerid == targetid) return 0;

    if (amount < MIN_BANK_AMOUNT)
    {
        SendClientMessage(playerid, COLOR_RED,
            "Invalid transfer amount.");
        return 0;
    }

    if (PlayerInfo[playerid][pBankMoney] < amount)
    {
        SendClientMessage(playerid, COLOR_RED,
            "Insufficient bank balance.");
        return 0;
    }

    if (PlayerInfo[targetid][pBankMoney] > MAX_MONEY_AMOUNT - amount)
    {
        SendClientMessage(playerid, COLOR_RED,
            "The recipient bank balance is too high.");
        return 0;
    }

    PlayerInfo[playerid][pBankMoney] -= amount;
    PlayerInfo[targetid][pBankMoney] += amount;

    SendClientMessage(playerid, COLOR_GREEN,
        "Bank transfer completed.");

    SendClientMessage(targetid, COLOR_GREEN,
        "You received a bank transfer.");

    return 1;
}

//------------------------------------------------------
// BANK MENU
//------------------------------------------------------

stock ShowBankMenu(playerid)
{
    if (!IsPlayerLoggedIn(playerid)) return 0;

    new message[256];

    format(message, sizeof(message),
        "Cash: $%d\nBank balance: $%d\n\nDeposit\nWithdraw\nTransfer",
        PlayerInfo[playerid][pMoney],
        PlayerInfo[playerid][pBankMoney]);

    ShowPlayerDialog(playerid,
        DIALOG_BANK_MAIN,
        DIALOG_STYLE_LIST,
        "NEW STATE BANK",
        "Deposit money\nWithdraw money\nTransfer money\nAccount balance",
        "Select",
        "Close");

    return 1;
}

//------------------------------------------------------
// BANK COMMAND HANDLER
//------------------------------------------------------

forward NewState_OnOtherCommand(playerid, cmdtext[]);

public NewState_OnOtherCommand(playerid, cmdtext[])
{
    if (!IsPlayerLoggedIn(playerid)) return 1;

    if (!strcmp(cmdtext, "/bank", true))
    {
        ShowBankMenu(playerid);
        return 1;
    }

    if (!strcmp(cmdtext, "/cash", true))
    {
        new message[128];

        format(message, sizeof(message),
            "Your cash: $%d | Bank: $%d",
            PlayerInfo[playerid][pMoney],
            PlayerInfo[playerid][pBankMoney]);

        SendClientMessage(playerid, COLOR_GREEN, message);
        return 1;
    }

    if (!strcmp(cmdtext, "/deposit", true))
    {
        ShowPlayerDialog(playerid,
            DIALOG_BANK_DEPOSIT,
            DIALOG_STYLE_INPUT,
            "BANK DEPOSIT",
            "Enter the amount you want to deposit:",
            "Deposit",
            "Cancel");
        return 1;
    }

    if (!strcmp(cmdtext, "/withdraw", true))
    {
        ShowPlayerDialog(playerid,
            DIALOG_BANK_WITHDRAW,
            DIALOG_STYLE_INPUT,
            "BANK WITHDRAWAL",
            "Enter the amount you want to withdraw:",
            "Withdraw",
            "Cancel");
        return 1;
    }

    return CallLocalFunction(
        "NewState_OnRemainingCommand",
        "is",
        playerid,
        cmdtext);
}

//------------------------------------------------------
// BANK DIALOG HANDLER
//------------------------------------------------------

forward NewState_OnUnusedDialog(playerid, dialogid, response, inputtext[]);

public NewState_OnUnusedDialog(playerid, dialogid, response, inputtext[])
{
    if (dialogid == DIALOG_BANK_MAIN)
    {
        if (!response) return 1;

        if (listitem == 0)
        {
            ShowPlayerDialog(playerid,
                DIALOG_BANK_DEPOSIT,
                DIALOG_STYLE_INPUT,
                "BANK DEPOSIT",
                "Enter deposit amount:",
                "Deposit",
                "Cancel");
            return 1;
        }

        if (listitem == 1)
        {
            ShowPlayerDialog(playerid,
                DIALOG_BANK_WITHDRAW,
                DIALOG_STYLE_INPUT,
                "BANK WITHDRAWAL",
                "Enter withdrawal amount:",
                "Withdraw",
                "Cancel");
            return 1;
        }

        if (listitem == 2)
        {
            SendClientMessage(playerid, COLOR_YELLOW,
                "Use /transfer to transfer money.");
            return 1;
        }

        if (listitem == 3)
        {
            new balance[128];

            format(balance, sizeof(balance),
                "Cash: $%d | Bank: $%d",
                PlayerInfo[playerid][pMoney],
                PlayerInfo[playerid][pBankMoney]);

            ShowPlayerDialog(playerid,
                -1,
                DIALOG_STYLE_MSGBOX,
                "BANK BALANCE",
                balance,
                "Close",
                "");
            return 1;
        }

        return 1;
    }

    if (dialogid == DIALOG_BANK_DEPOSIT)
    {
        if (!response) return 1;

        new amount = strval(inputtext);

        if (amount <= 0)
        {
            SendClientMessage(playerid, COLOR_RED,
                "Enter a valid amount.");
            return 1;
        }

        DepositBankMoney(playerid, amount);
        return 1;
    }

    if (dialogid == DIALOG_BANK_WITHDRAW)
    {
        if (!response) return 1;

        new amount = strval(inputtext);

        if (amount <= 0)
        {
            SendClientMessage(playerid, COLOR_RED,
                "Enter a valid amount.");
            return 1;
        }

        WithdrawBankMoney(playerid, amount);
        return 1;
    }

    return 0;
}

//------------------------------------------------------
// ECONOMY STATUS
//------------------------------------------------------

stock GetPlayerTotalWealth(playerid)
{
    if (!IsPlayerLoggedIn(playerid)) return 0;

    return PlayerInfo[playerid][pMoney] +
        PlayerInfo[playerid][pBankMoney];
}

//------------------------------------------------------
// END OF PART 4
//------------------------------------------------------
#define DIALOG_JOB_INFO 1300

#define JOB_UNEMPLOYED 0
#define JOB_TAXI 1
#define JOB_TRUCKER 2
#define JOB_MECHANIC 3
#define JOB_FARMER 4
#define JOB_GARBAGE 5
#define JOB_FISHERMAN 6

#define JOB_TAXI_PAY 350
#define JOB_TRUCKER_PAY 500
#define JOB_MECHANIC_PAY 400
#define JOB_FARMER_PAY 300
#define JOB_GARBAGE_PAY 325
#define JOB_FISHERMAN_PAY 375

new PlayerLastWork[MAX_PLAYERS];
new PlayerWorkCount[MAX_PLAYERS];

stock GetJobName(jobid, output[], size)
{
    switch (jobid)
    {
        case JOB_UNEMPLOYED: format(output, size, "Unemployed");
        case JOB_TAXI: format(output, size, "Taxi Driver");
        case JOB_TRUCKER: format(output, size, "Trucker");
        case JOB_MECHANIC: format(output, size, "Mechanic");
        case JOB_FARMER: format(output, size, "Farmer");
        case JOB_GARBAGE: format(output, size, "Garbage Collector");
        case JOB_FISHERMAN: format(output, size, "Fisherman");
        default: format(output, size, "Unknown");
    }
    return 1;
}

stock GetJobSalary(jobid)
{
    switch (jobid)
    {
        case JOB_TAXI: return JOB_TAXI_PAY;
        case JOB_TRUCKER: return JOB_TRUCKER_PAY;
        case JOB_MECHANIC: return JOB_MECHANIC_PAY;
        case JOB_FARMER: return JOB_FARMER_PAY;
        case JOB_GARBAGE: return JOB_GARBAGE_PAY;
        case JOB_FISHERMAN: return JOB_FISHERMAN_PAY;
    }
    return 0;
}

stock ShowAvailableJobs(playerid)
{
    new message[1024];

    format(message, sizeof(message),
        "JOB CENTER\n\n");
    strcat(message, "1. Taxi Driver - $350 per work\n");
    strcat(message, "2. Trucker - $500 per work\n");
    strcat(message, "3. Mechanic - $400 per work\n");
    strcat(message, "4. Farmer - $300 per work\n");
    strcat(message, "5. Garbage Collector - $325 per work\n");
    strcat(message, "6. Fisherman - $375 per work\n\n");
    strcat(message, "Use /jobapply [ID] to apply.\n");
    strcat(message, "Use /jobinfo to view your current job.");

    ShowPlayerDialog(playerid, DIALOG_JOB_INFO,
        DIALOG_STYLE_MSGBOX,
        "NEW STATE RP - Jobs",
        message,
        "Close", "");
    return 1;
}

stock ApplyForJob(playerid, jobid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (jobid < JOB_TAXI || jobid > JOB_FISHERMAN)
    {
        SendClientMessage(playerid, COLOR_RED,
            "Invalid job ID. Use /jobs.");
        return 0;
    }

    if (PlayerInfo[playerid][pJob] == jobid)
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "You already have this job.");
        return 0;
    }

    PlayerInfo[playerid][pJob] = jobid;
    PlayerInfo[playerid][pJobRank] = 1;
    PlayerWorkCount[playerid] = 0;

    new jobname[32];
    new message[128];

    GetJobName(jobid, jobname, sizeof(jobname));

    format(message, sizeof(message),
        "You are now employed as a %s.", jobname);
    SendClientMessage(playerid, COLOR_GREEN, message);

    SendClientMessage(playerid, COLOR_WHITE,
        "Use /work to perform your job and earn money.");

    return 1;
}

stock ShowPlayerJob(playerid)
{
    new jobname[32];
    new message[256];

    GetJobName(PlayerInfo[playerid][pJob],
        jobname, sizeof(jobname));

    format(message, sizeof(message),
        "Your Job: %s\nJob Rank: %d\nSalary per work: $%d\nTotal completed work: %d",
        jobname,
        PlayerInfo[playerid][pJobRank],
        GetJobSalary(PlayerInfo[playerid][pJob]),
        PlayerWorkCount[playerid]);

    ShowPlayerDialog(playerid, DIALOG_JOB_INFO,
        DIALOG_STYLE_MSGBOX,
        "Your Employment",
        message,
        "Close", "");
    return 1;
}

stock QuitPlayerJob(playerid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (PlayerInfo[playerid][pJob] == JOB_UNEMPLOYED)
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "You do not currently have a job.");
        return 0;
    }

    PlayerInfo[playerid][pJob] = JOB_UNEMPLOYED;
    PlayerInfo[playerid][pJobRank] = 0;
    PlayerWorkCount[playerid] = 0;

    SendClientMessage(playerid, COLOR_GREEN,
        "You have resigned from your job.");
    return 1;
}

stock PerformJobWork(playerid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    new jobid = PlayerInfo[playerid][pJob];

    if (jobid == JOB_UNEMPLOYED)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You need a job first. Use /jobs.");
        return 0;
    }

    new currentTime = GetTickCount();

    if (currentTime - PlayerLastWork[playerid] < 30000)
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "You must wait before working again.");
        return 0;
    }

    new salary = GetJobSalary(jobid);

    if (salary <= 0)
    {
        SendClientMessage(playerid, COLOR_RED,
            "Your job salary is invalid.");
        return 0;
    }

    PlayerLastWork[playerid] = currentTime;
    PlayerWorkCount[playerid]++;

    GivePlayerCash(playerid, salary);

    new message[128];

    format(message, sizeof(message),
        "Work completed! You earned $%d.", salary);
    SendClientMessage(playerid, COLOR_GREEN, message);

    format(message, sizeof(message),
        "Total completed work: %d.", PlayerWorkCount[playerid]);
    SendClientMessage(playerid, COLOR_WHITE, message);

    return 1;
}

stock ResetPlayerJobData(playerid)
{
    PlayerLastWork[playerid] = 0;
    PlayerWorkCount[playerid] = 0;
    return 1;
}

forward NewState_OnRemainingCommand(playerid, cmdtext[]);
public NewState_OnRemainingCommand(playerid, cmdtext[])
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (!strcmp(cmdtext, "/jobs", true))
    {
        return ShowAvailableJobs(playerid);
    }

    if (!strcmp(cmdtext, "/jobinfo", true))
    {
        return ShowPlayerJob(playerid);
    }

    if (!strcmp(cmdtext, "/jobquit", true))
    {
        return QuitPlayerJob(playerid);
    }

    if (!strcmp(cmdtext, "/work", true))
    {
        return PerformJobWork(playerid);
    }

    if (!strncmp(cmdtext, "/jobapply ", 10, true))
    {
        new jobid = strval(cmdtext[10]);
        return ApplyForJob(playerid, jobid);
    }

    if (!strcmp(cmdtext, "/jobapply", true))
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "Usage: /jobapply [1-6]");
        return 1;
    }

    return 0;
}

// END OF PART 5
#define FACTION_NONE 0
#define FACTION_POLICE 1
#define FACTION_MEDIC 2
#define FACTION_GOVERNMENT 3
#define FACTION_NEWS 4
#define FACTION_MAFIA 5

#define FACTION_MAX_RANK 10

stock GetFactionName(factionid, output[], size)
{
    switch (factionid)
    {
        case FACTION_POLICE:
            format(output, size, "Police Department");

        case FACTION_MEDIC:
            format(output, size, "Medical Department");

        case FACTION_GOVERNMENT:
            format(output, size, "Government");

        case FACTION_NEWS:
            format(output, size, "News Agency");

        case FACTION_MAFIA:
            format(output, size, "Mafia");

        default:
            format(output, size, "No Faction");
    }
    return 1;
}

stock GetFactionRankName(rank, output[], size)
{
    switch (rank)
    {
        case 1: format(output, size, "Recruit");
        case 2: format(output, size, "Member");
        case 3: format(output, size, "Senior Member");
        case 4: format(output, size, "Officer");
        case 5: format(output, size, "Senior Officer");
        case 6: format(output, size, "Lieutenant");
        case 7: format(output, size, "Captain");
        case 8: format(output, size, "Commander");
        case 9: format(output, size, "Deputy Leader");
        case 10: format(output, size, "Leader");
        default: format(output, size, "Unranked");
    }
    return 1;
}

stock IsValidFaction(factionid)
{
    return (factionid >= FACTION_POLICE
        && factionid <= FACTION_MAFIA);
}

stock ShowFactionList(playerid)
{
    new message[512];

    format(message, sizeof(message),
        "AVAILABLE FACTIONS\n\n");

    strcat(message, "1. Police Department\n");
    strcat(message, "2. Medical Department\n");
    strcat(message, "3. Government\n");
    strcat(message, "4. News Agency\n");
    strcat(message, "5. Mafia\n\n");

    strcat(message,
        "Faction membership requires approval from a leader.");

    ShowPlayerDialog(playerid, 1400,
        DIALOG_STYLE_MSGBOX,
        "NEW STATE RP - Factions",
        message,
        "Close", "");

    return 1;
}

stock ShowFactionInformation(playerid)
{
    new factionName[48];
    new rankName[32];
    new message[256];

    GetFactionName(
        PlayerInfo[playerid][pFaction],
        factionName,
        sizeof(factionName)
    );

    GetFactionRankName(
        PlayerInfo[playerid][pFactionRank],
        rankName,
        sizeof(rankName)
    );

    format(message, sizeof(message),
        "Faction: %s\nRank: %s\nRank Level: %d\n\nUse /factions to view available factions.",
        factionName,
        rankName,
        PlayerInfo[playerid][pFactionRank]
    );

    ShowPlayerDialog(playerid, 1401,
        DIALOG_STYLE_MSGBOX,
        "Your Faction",
        message,
        "Close", "");

    return 1;
}

stock ApplyForFaction(playerid, factionid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (!IsValidFaction(factionid))
    {
        SendClientMessage(playerid, COLOR_RED,
            "Invalid faction ID. Use /factions.");
        return 0;
    }

    if (PlayerInfo[playerid][pFaction] != FACTION_NONE)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You are already in a faction.");
        return 0;
    }

    new factionName[48];
    new message[128];

    GetFactionName(factionid,
        factionName, sizeof(factionName));

    format(message, sizeof(message),
        "Your application for %s has been submitted.",
        factionName);

    SendClientMessage(playerid, COLOR_GREEN, message);

    SendClientMessage(playerid, COLOR_WHITE,
        "A faction leader must approve your application.");

    return 1;
}

stock SetPlayerFaction(playerid, factionid, rank)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (factionid != FACTION_NONE
        && !IsValidFaction(factionid))
        return 0;

    if (rank < 0 || rank > FACTION_MAX_RANK)
        return 0;

    if (factionid == FACTION_NONE)
        rank = 0;

    PlayerInfo[playerid][pFaction] = factionid;
    PlayerInfo[playerid][pFactionRank] = rank;

    new factionName[48];
    new rankName[32];
    new message[160];

    GetFactionName(factionid,
        factionName, sizeof(factionName));

    GetFactionRankName(rank,
        rankName, sizeof(rankName));

    format(message, sizeof(message),
        "Your faction has been changed to %s. Rank: %s.",
        factionName, rankName);

    SendClientMessage(playerid, COLOR_GREEN, message);

    return 1;
}

stock RemovePlayerFromFaction(playerid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (PlayerInfo[playerid][pFaction] == FACTION_NONE)
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "You are not in a faction.");
        return 0;
    }

    PlayerInfo[playerid][pFaction] = FACTION_NONE;
    PlayerInfo[playerid][pFactionRank] = 0;

    SendClientMessage(playerid, COLOR_YELLOW,
        "You have been removed from your faction.");

    return 1;
}

stock IsPlayerFactionMember(playerid, factionid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    return (PlayerInfo[playerid][pFaction] == factionid);
}

stock IsPlayerFactionLeader(playerid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    return (
        PlayerInfo[playerid][pFaction] != FACTION_NONE
        && PlayerInfo[playerid][pFactionRank] >= 10
    );
}

stock GetFactionOnlineCount(factionid)
{
    new count = 0;

    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (IsPlayerConnected(i)
            && PlayerInfo[i][pLoggedIn]
            && PlayerInfo[i][pFaction] == factionid)
        {
            count++;
        }
    }

    return count;
}

stock SendFactionMessage(factionid, color, message[])
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (IsPlayerConnected(i)
            && PlayerInfo[i][pLoggedIn]
            && PlayerInfo[i][pFaction] == factionid)
        {
            SendClientMessage(i, color, message);
        }
    }

    return 1;
}

stock ShowFactionOnlineCount(playerid)
{
    new message[128];

    format(message, sizeof(message),
        "Your faction currently has %d member(s) online.",
        GetFactionOnlineCount(
            PlayerInfo[playerid][pFaction]
        )
    );

    SendClientMessage(playerid, COLOR_WHITE, message);
    return 1;
}

forward NewState_OnFactionCommand(playerid, cmdtext[]);
public NewState_OnFactionCommand(playerid, cmdtext[])
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (!strcmp(cmdtext, "/factions", true))
        return ShowFactionList(playerid);

    if (!strcmp(cmdtext, "/factioninfo", true))
        return ShowFactionInformation(playerid);

    if (!strcmp(cmdtext, "/factiononline", true))
    {
        if (PlayerInfo[playerid][pFaction] == FACTION_NONE)
        {
            SendClientMessage(playerid, COLOR_RED,
                "You are not in a faction.");
            return 1;
        }

        return ShowFactionOnlineCount(playerid);
    }

    if (!strcmp(cmdtext, "/factionleave", true))
        return RemovePlayerFromFaction(playerid);

    if (!strncmp(cmdtext, "/factionapply ", 14, true))
    {
        new factionid = strval(cmdtext[14]);
        return ApplyForFaction(playerid, factionid);
    }

    if (!strcmp(cmdtext, "/factionapply", true))
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "Usage: /factionapply [1-5]");
        return 1;
    }

    if (!strcmp(cmdtext, "/f", true))
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "Usage: /f [message]");
        return 1;
    }

    if (!strncmp(cmdtext, "/f ", 3, true))
    {
        if (PlayerInfo[playerid][pFaction] == FACTION_NONE)
        {
            SendClientMessage(playerid, COLOR_RED,
                "You are not in a faction.");
            return 1;
        }

        new message[144];
        new playerName[MAX_PLAYER_NAME + 1];
        new output[192];

        GetPlayerName(playerid, playerName,
            sizeof(playerName));

        format(message, sizeof(message), "%s", cmdtext[3]);

        if (!strlen(message))
            return 1;

        format(output, sizeof(output),
            "[FACTION] %s: %s", playerName, message);

        SendFactionMessage(
            PlayerInfo[playerid][pFaction],
            COLOR_LIGHTBLUE,
            output
        );

        return 1;
    }

    return 0;
}

// END OF PART 6
#define DIALOG_POLICE_INFO 1500
#define DIALOG_WANTED_LIST 1501

#define MAX_WANTED_LEVEL 6
#define POLICE_FACTION FACTION_POLICE

#define POLICE_ARREST_RANGE 5.0
#define POLICE_CUFF_RANGE 5.0

new PlayerCuffed[MAX_PLAYERS];
new PlayerJailTimer[MAX_PLAYERS];

stock GetWantedStars(playerid)
{
    return PlayerInfo[playerid][pWantedLevel];
}

stock SetWantedLevel(playerid, level)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (level < 0)
        level = 0;

    if (level > MAX_WANTED_LEVEL)
        level = MAX_WANTED_LEVEL;

    PlayerInfo[playerid][pWantedLevel] = level;

    new message[96];

    format(message, sizeof(message),
        "Your wanted level is now %d/%d.",
        level, MAX_WANTED_LEVEL);

    SendClientMessage(playerid, COLOR_YELLOW, message);

    return 1;
}

stock AddWantedLevel(playerid, amount)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    return SetWantedLevel(
        playerid,
        PlayerInfo[playerid][pWantedLevel] + amount
    );
}

stock ClearWantedLevel(playerid)
{
    return SetWantedLevel(playerid, 0);
}

stock IsPoliceOfficer(playerid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    return (
        PlayerInfo[playerid][pFaction] == POLICE_FACTION
        && PlayerInfo[playerid][pFactionRank] >= 1
    );
}

stock IsPlayerNearPlayer(playerid, targetid, Float:range)
{
    if (!IsPlayerConnected(playerid)
        || !IsPlayerConnected(targetid))
        return 0;

    new Float:x1, Float:y1, Float:z1;
    new Float:x2, Float:y2, Float:z2;

    GetPlayerPos(playerid, x1, y1, z1);
    GetPlayerPos(targetid, x2, y2, z2);

    if (GetPlayerInterior(playerid)
        != GetPlayerInterior(targetid))
        return 0;

    if (GetPlayerVirtualWorld(playerid)
        != GetPlayerVirtualWorld(targetid))
        return 0;

    return (
        GetDistanceBetweenPoints3D(
            x1, y1, z1, x2, y2, z2
        ) <= range
    );
}

stock ShowWantedList(playerid)
{
    if (!IsPoliceOfficer(playerid))
    {
        SendClientMessage(playerid, COLOR_RED,
            "Only police officers can use this command.");
        return 0;
    }

    new message[1024];
    new line[96];
    new playerName[MAX_PLAYER_NAME + 1];
    new count = 0;

    format(message, sizeof(message),
        "WANTED SUSPECTS\n\n");

    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (IsPlayerConnected(i)
            && PlayerInfo[i][pLoggedIn]
            && PlayerInfo[i][pWantedLevel] > 0)
        {
            GetPlayerName(i, playerName,
                sizeof(playerName));

            format(line, sizeof(line),
                "%s - Wanted Level %d\n",
                playerName,
                PlayerInfo[i][pWantedLevel]);

            strcat(message, line);
            count++;
        }
    }

    if (!count)
        strcat(message, "No wanted suspects online.");

    ShowPlayerDialog(playerid, DIALOG_WANTED_LIST,
        DIALOG_STYLE_MSGBOX,
        "Police Department",
        message,
        "Close", "");

    return 1;
}

stock ArrestPlayer(playerid, targetid)
{
    if (!IsPoliceOfficer(playerid))
        return 0;

    if (!IsPlayerConnected(targetid)
        || !PlayerInfo[targetid][pLoggedIn])
        return 0;

    if (targetid == playerid)
        return 0;

    if (!IsPlayerNearPlayer(
        playerid, targetid, POLICE_ARREST_RANGE))
    {
        SendClientMessage(playerid, COLOR_RED,
            "You are too far away from the suspect.");
        return 0;
    }

    if (PlayerInfo[targetid][pWantedLevel] <= 0)
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "This player is not wanted.");
        return 0;
    }

    new jailTime =
        PlayerInfo[targetid][pWantedLevel] * 60;

    PlayerInfo[targetid][pJailTime] = jailTime;
    PlayerInfo[targetid][pWantedLevel] = 0;

    PlayerCuffed[targetid] = 0;

    ResetPlayerWeapons(targetid);
    SetPlayerInterior(targetid, 0);
    SetPlayerVirtualWorld(targetid, 0);

    SetPlayerPos(targetid, 264.6288, 77.5742, 1001.0391);
    SetPlayerFacingAngle(targetid, 180.0);

    TogglePlayerControllable(targetid, 1);

    new message[144];
    new officerName[MAX_PLAYER_NAME + 1];
    new suspectName[MAX_PLAYER_NAME + 1];

    GetPlayerName(playerid, officerName,
        sizeof(officerName));

    GetPlayerName(targetid, suspectName,
        sizeof(suspectName));

    format(message, sizeof(message),
        "You arrested %s for %d seconds.",
        suspectName, jailTime);

    SendClientMessage(playerid, COLOR_GREEN, message);

    format(message, sizeof(message),
        "Officer %s arrested you. Jail time: %d seconds.",
        officerName, jailTime);

    SendClientMessage(targetid, COLOR_RED, message);

    return 1;
}

stock ReleasePlayerFromJail(playerid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    PlayerInfo[playerid][pJailTime] = 0;

    SetPlayerInterior(playerid, 0);
    SetPlayerVirtualWorld(playerid, 0);

    SetPlayerPos(playerid,
        SPAWN_X, SPAWN_Y, SPAWN_Z);

    SetPlayerFacingAngle(playerid, 0.0);

    SendClientMessage(playerid, COLOR_GREEN,
        "You have been released from jail.");

    return 1;
}

stock ShowPoliceInformation(playerid)
{
    if (!IsPoliceOfficer(playerid))
    {
        SendClientMessage(playerid, COLOR_RED,
            "You are not a police officer.");
        return 0;
    }

    ShowPlayerDialog(playerid, DIALOG_POLICE_INFO,
        DIALOG_STYLE_MSGBOX,
        "Police Department",
        "POLICE COMMANDS\n\n/arrest [playerid]\n/cuff [playerid]\n/uncuff [playerid]\n/wanted\n/clearwanted [playerid]\n\nUse these commands responsibly.",
        "Close", "");

    return 1;
}

stock CuffPlayer(playerid, targetid)
{
    if (!IsPoliceOfficer(playerid))
        return 0;

    if (!IsPlayerConnected(targetid)
        || !PlayerInfo[targetid][pLoggedIn])
        return 0;

    if (!IsPlayerNearPlayer(
        playerid, targetid, POLICE_CUFF_RANGE))
    {
        SendClientMessage(playerid, COLOR_RED,
            "You are too far away.");
        return 0;
    }

    if (PlayerCuffed[targetid])
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "This player is already cuffed.");
        return 0;
    }

    PlayerCuffed[targetid] = 1;
    TogglePlayerControllable(targetid, 0);

    SendClientMessage(playerid, COLOR_GREEN,
        "You handcuffed the player.");

    SendClientMessage(targetid, COLOR_RED,
        "A police officer has handcuffed you.");

    return 1;
}

stock UncuffPlayer(playerid, targetid)
{
    if (!IsPoliceOfficer(playerid))
        return 0;

    if (!IsPlayerConnected(targetid)
        || !PlayerInfo[targetid][pLoggedIn])
        return 0;

    if (!PlayerCuffed[targetid])
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "This player is not cuffed.");
        return 0;
    }

    PlayerCuffed[targetid] = 0;
    TogglePlayerControllable(targetid, 1);

    SendClientMessage(playerid, COLOR_GREEN,
        "You removed the handcuffs.");

    SendClientMessage(targetid, COLOR_GREEN,
        "The handcuffs have been removed.");

    return 1;
}

stock UpdateJailTime()
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!IsPlayerConnected(i)
            || !PlayerInfo[i][pLoggedIn])
            continue;

        if (PlayerInfo[i][pJailTime] > 0)
        {
            PlayerInfo[i][pJailTime]--;

            if (PlayerInfo[i][pJailTime] <= 0)
                ReleasePlayerFromJail(i);
        }
    }

    return 1;
}

forward NewState_OnPoliceCommand(playerid, cmdtext[]);
public NewState_OnPoliceCommand(playerid, cmdtext[])
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (!strcmp(cmdtext, "/policehelp", true))
        return ShowPoliceInformation(playerid);

    if (!strcmp(cmdtext, "/wanted", true))
        return ShowWantedList(playerid);

    if (!strncmp(cmdtext, "/arrest ", 8, true))
    {
        return ArrestPlayer(
            playerid,
            strval(cmdtext[8])
        );
    }

    if (!strncmp(cmdtext, "/cuff ", 6, true))
    {
        return CuffPlayer(
            playerid,
            strval(cmdtext[6])
        );
    }

    if (!strncmp(cmdtext, "/uncuff ", 8, true))
    {
        return UncuffPlayer(
            playerid,
            strval(cmdtext[8])
        );
    }

    if (!strncmp(cmdtext, "/clearwanted ", 13, true))
    {
        if (!IsPoliceOfficer(playerid))
            return 0;

        new targetid = strval(cmdtext[13]);

        if (!IsPlayerConnected(targetid)
            || !PlayerInfo[targetid][pLoggedIn])
            return 0;

        ClearWantedLevel(targetid);

        SendClientMessage(playerid, COLOR_GREEN,
            "The suspect's wanted level has been cleared.");

        return 1;
    }

    return 0;
}

// END OF PART 7
#define MAX_PLAYER_VEHICLES 3
#define MAX_SERVER_VEHICLES 200

#define DIALOG_VEHICLE_INFO 1600

#define VEHICLE_PRICE 15000
#define VEHICLE_FUEL_MAX 100.0
#define VEHICLE_FUEL_USE 0.05

new PlayerVehicleCount[MAX_PLAYERS];
new PlayerVehicleIDs[MAX_PLAYERS][MAX_PLAYER_VEHICLES];
new Float:VehicleFuel[MAX_SERVER_VEHICLES];
new bool:VehicleCreated[MAX_SERVER_VEHICLES];

stock ResetPlayerVehicleData(playerid)
{
    PlayerVehicleCount[playerid] = 0;

    for (new i = 0; i < MAX_PLAYER_VEHICLES; i++)
    {
        PlayerVehicleIDs[playerid][i] = INVALID_VEHICLE_ID;
    }

    return 1;
}

stock IsPlayerVehicleOwner(playerid, vehicleid)
{
    for (new i = 0; i < MAX_PLAYER_VEHICLES; i++)
    {
        if (PlayerVehicleIDs[playerid][i] == vehicleid)
            return 1;
    }

    return 0;
}

stock GetPlayerFreeVehicleSlot(playerid)
{
    for (new i = 0; i < MAX_PLAYER_VEHICLES; i++)
    {
        if (PlayerVehicleIDs[playerid][i] == INVALID_VEHICLE_ID)
            return i;
    }

    return -1;
}

stock CreatePlayerVehicle(playerid, modelid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (PlayerVehicleCount[playerid] >= MAX_PLAYER_VEHICLES)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You already own the maximum number of vehicles.");
        return 0;
    }

    if (modelid < 400 || modelid > 611)
    {
        SendClientMessage(playerid, COLOR_RED,
            "Invalid vehicle model.");
        return 0;
    }

    if (PlayerInfo[playerid][pMoney] < VEHICLE_PRICE)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You need $15,000 to buy a vehicle.");
        return 0;
    }

    new slot = GetPlayerFreeVehicleSlot(playerid);

    if (slot == -1)
        return 0;

    new Float:x, Float:y, Float:z;
    new Float:angle;

    GetPlayerPos(playerid, x, y, z);
    GetPlayerFacingAngle(playerid, angle);

    new vehicleid = CreateVehicle(
        modelid,
        x + 3.0,
        y,
        z,
        angle,
        1,
        1,
        -1
    );

    if (vehicleid == INVALID_VEHICLE_ID)
    {
        SendClientMessage(playerid, COLOR_RED,
            "Vehicle creation failed.");
        return 0;
    }

    RemovePlayerCash(playerid, VEHICLE_PRICE);

    PlayerVehicleIDs[playerid][slot] = vehicleid;
    PlayerVehicleCount[playerid]++;

    VehicleFuel[vehicleid] = VEHICLE_FUEL_MAX;
    VehicleCreated[vehicleid] = true;

    SendClientMessage(playerid, COLOR_GREEN,
        "Vehicle purchased successfully!");

    SendClientMessage(playerid, COLOR_WHITE,
        "Use /myvehicles to view your vehicles.");

    return 1;
}

stock DestroyPlayerVehicles(playerid)
{
    for (new i = 0; i < MAX_PLAYER_VEHICLES; i++)
    {
        new vehicleid = PlayerVehicleIDs[playerid][i];

        if (vehicleid != INVALID_VEHICLE_ID
            && VehicleCreated[vehicleid])
        {
            DestroyVehicle(vehicleid);

            VehicleCreated[vehicleid] = false;
            VehicleFuel[vehicleid] = 0.0;

            PlayerVehicleIDs[playerid][i] = INVALID_VEHICLE_ID;
        }
    }

    PlayerVehicleCount[playerid] = 0;
    return 1;
}

stock ShowPlayerVehicles(playerid)
{
    new message[512];
    new line[96];

    format(message, sizeof(message),
        "YOUR VEHICLES\n\n");

    new count = 0;

    for (new i = 0; i < MAX_PLAYER_VEHICLES; i++)
    {
        new vehicleid = PlayerVehicleIDs[playerid][i];

        if (vehicleid != INVALID_VEHICLE_ID
            && VehicleCreated[vehicleid])
        {
            format(line, sizeof(line),
                "Vehicle ID: %d | Fuel: %.1f%%\n",
                vehicleid,
                VehicleFuel[vehicleid]);

            strcat(message, line);
            count++;
        }
    }

    if (!count)
        strcat(message, "You do not own any vehicles.");

    ShowPlayerDialog(playerid, DIALOG_VEHICLE_INFO,
        DIALOG_STYLE_MSGBOX,
        "Vehicle Garage",
        message,
        "Close", "");

    return 1;
}

stock RefuelPlayerVehicle(playerid)
{
    if (!IsPlayerInAnyVehicle(playerid))
    {
        SendClientMessage(playerid, COLOR_RED,
            "You must be inside your vehicle.");
        return 0;
    }

    new vehicleid = GetPlayerVehicleID(playerid);

    if (!IsPlayerVehicleOwner(playerid, vehicleid))
    {
        SendClientMessage(playerid, COLOR_RED,
            "You do not own this vehicle.");
        return 0;
    }

    if (VehicleFuel[vehicleid] >= VEHICLE_FUEL_MAX)
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "Your fuel tank is already full.");
        return 0;
    }

    if (PlayerInfo[playerid][pMoney] < 500)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You need $500 to refuel.");
        return 0;
    }

    RemovePlayerCash(playerid, 500);
    VehicleFuel[vehicleid] = VEHICLE_FUEL_MAX;

    SendClientMessage(playerid, COLOR_GREEN,
        "Your vehicle has been refueled.");

    return 1;
}

stock ShowVehicleFuel(playerid)
{
    if (!IsPlayerInAnyVehicle(playerid))
    {
        SendClientMessage(playerid, COLOR_RED,
            "You must be inside a vehicle.");
        return 0;
    }

    new vehicleid = GetPlayerVehicleID(playerid);
    new message[96];

    format(message, sizeof(message),
        "Vehicle fuel: %.1f%%",
        VehicleFuel[vehicleid]);

    SendClientMessage(playerid, COLOR_WHITE, message);
    return 1;
}

stock UpdateVehicleFuel()
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!IsPlayerConnected(i)
            || !PlayerInfo[i][pLoggedIn])
            continue;

        if (!IsPlayerInAnyVehicle(i))
            continue;

        new vehicleid = GetPlayerVehicleID(i);

        if (!VehicleCreated[vehicleid])
            continue;

        if (GetPlayerState(i) != PLAYER_STATE_DRIVER)
            continue;

        if (VehicleFuel[vehicleid] > 0.0)
        {
            VehicleFuel[vehicleid] -= VEHICLE_FUEL_USE;

            if (VehicleFuel[vehicleid] < 0.0)
                VehicleFuel[vehicleid] = 0.0;
        }

        if (VehicleFuel[vehicleid] <= 0.0)
        {
            SetVehicleVelocity(vehicleid, 0.0, 0.0, 0.0);

            SendClientMessage(i, COLOR_RED,
                "Your vehicle is out of fuel.");
        }
    }

    return 1;
}

stock FindPlayerVehicle(playerid, vehicleid)
{
    if (!IsPlayerConnected(playerid))
        return 0;

    if (!IsPlayerVehicleOwner(playerid, vehicleid))
        return 0;

    return 1;
}

forward NewState_OnVehicleCommand(playerid, cmdtext[]);
public NewState_OnVehicleCommand(playerid, cmdtext[])
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (!strcmp(cmdtext, "/myvehicles", true))
        return ShowPlayerVehicles(playerid);

    if (!strcmp(cmdtext, "/refuel", true))
        return RefuelPlayerVehicle(playerid);

    if (!strcmp(cmdtext, "/fuel", true))
        return ShowVehicleFuel(playerid);

    if (!strcmp(cmdtext, "/buyvehicle", true))
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "Usage: /buyvehicle [modelid]");
        return 1;
    }

    if (!strncmp(cmdtext, "/buyvehicle ", 12, true))
    {
        return CreatePlayerVehicle(
            playerid,
            strval(cmdtext[12])
        );
    }

    return 0;
}

// END OF PART 8
#define MAX_HOUSES 50
#define DIALOG_HOUSE_INFO 1700

#define HOUSE_PRICE 50000
#define HOUSE_RENT 500

#define HOUSE_INTERIOR 3
#define HOUSE_WORLD_BASE 1000

new HouseOwner[MAX_HOUSES][MAX_PLAYER_NAME + 1];
new HousePickup[MAX_HOUSES];
new HouseOwned[MAX_HOUSES];
new HouseInteriorID[MAX_HOUSES];
new HouseVirtualWorld[MAX_HOUSES];
new Float:HouseX[MAX_HOUSES];
new Float:HouseY[MAX_HOUSES];
new Float:HouseZ[MAX_HOUSES];

new PlayerInsideHouse[MAX_PLAYERS];

stock InitializeHouses()
{
    for (new i = 0; i < MAX_HOUSES; i++)
    {
        HouseOwner[i][0] = EOS;
        HouseOwned[i] = 0;
        HouseInteriorID[i] = HOUSE_INTERIOR;
        HouseVirtualWorld[i] = HOUSE_WORLD_BASE + i;
        HousePickup[i] = INVALID_PICKUP_ID;
        HouseX[i] = 0.0;
        HouseY[i] = 0.0;
        HouseZ[i] = 0.0;
    }

    // Starter properties in Los Santos.
    HouseX[0] = 1481.0;
    HouseY[0] = -1771.0;
    HouseZ[0] = 18.8;

    HouseX[1] = 1525.0;
    HouseY[1] = -1678.0;
    HouseZ[1] = 13.5;

    HouseX[2] = 1352.0;
    HouseY[2] = -1759.0;
    HouseZ[2] = 13.5;

    for (new h = 0; h < 3; h++)
    {
        HousePickup[h] = CreatePickup(
            1273, 1,
            HouseX[h], HouseY[h], HouseZ[h],
            0
        );
    }

    return 1;
}

stock GetPlayerOwnedHouse(playerid)
{
    new playerName[MAX_PLAYER_NAME + 1];
    GetPlayerName(playerid, playerName, sizeof(playerName));

    for (new h = 0; h < MAX_HOUSES; h++)
    {
        if (HouseOwned[h]
            && !strcmp(HouseOwner[h], playerName, true))
        {
            return h;
        }
    }

    return -1;
}

stock GetNearestHouse(playerid)
{
    new Float:x, Float:y, Float:z;
    GetPlayerPos(playerid, x, y, z);

    for (new h = 0; h < MAX_HOUSES; h++)
    {
        if (HouseX[h] == 0.0 && HouseY[h] == 0.0)
            continue;

        if (GetPlayerDistanceFromPoint(
            playerid,
            HouseX[h], HouseY[h], HouseZ[h]
        ) <= 3.0)
        {
            return h;
        }
    }

    return -1;
}

stock ShowHouseInformation(playerid, houseid)
{
    if (houseid < 0 || houseid >= MAX_HOUSES)
        return 0;

    new message[256];

    if (HouseOwned[houseid])
    {
        format(message, sizeof(message),
            "House ID: %d\nOwner: %s\nStatus: Owned\n\nUse /houseenter to enter.",
            houseid, HouseOwner[houseid]);
    }
    else
    {
        format(message, sizeof(message),
            "House ID: %d\nStatus: For Sale\nPrice: $%d\n\nUse /buyhouse to purchase.",
            houseid, HOUSE_PRICE);
    }

    ShowPlayerDialog(playerid, DIALOG_HOUSE_INFO,
        DIALOG_STYLE_MSGBOX,
        "NEW STATE RP - Property",
        message,
        "Close", "");

    return 1;
}

stock BuyHouse(playerid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    new houseid = GetNearestHouse(playerid);

    if (houseid == -1)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You are not near a house.");
        return 0;
    }

    if (HouseOwned[houseid])
    {
        SendClientMessage(playerid, COLOR_RED,
            "This house is already owned.");
        return 0;
    }

    if (GetPlayerOwnedHouse(playerid) != -1)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You already own a house.");
        return 0;
    }

    if (PlayerInfo[playerid][pMoney] < HOUSE_PRICE)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You need $50,000 to buy this house.");
        return 0;
    }

    GetPlayerName(
        playerid,
        HouseOwner[houseid],
        MAX_PLAYER_NAME + 1
    );

    HouseOwned[houseid] = 1;
    RemovePlayerCash(playerid, HOUSE_PRICE);

    SendClientMessage(playerid, COLOR_GREEN,
        "Congratulations! You purchased this house.");

    return 1;
}

stock EnterPlayerHouse(playerid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    new houseid = GetNearestHouse(playerid);

    if (houseid == -1)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You are not near a house entrance.");
        return 0;
    }

    if (!HouseOwned[houseid])
    {
        SendClientMessage(playerid, COLOR_RED,
            "You must purchase this house first.");
        return 0;
    }

    new playerName[MAX_PLAYER_NAME + 1];
    GetPlayerName(playerid, playerName, sizeof(playerName));

    if (strcmp(HouseOwner[houseid], playerName, true) != 0)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You do not own this house.");
        return 0;
    }

    PlayerInsideHouse[playerid] = houseid + 1;

    SetPlayerInterior(playerid, HouseInteriorID[houseid]);
    SetPlayerVirtualWorld(playerid, HouseVirtualWorld[houseid]);

    SetPlayerPos(playerid, 2496.0, -1692.0, 1014.7);
    SetPlayerFacingAngle(playerid, 90.0);

    SendClientMessage(playerid, COLOR_GREEN,
        "You entered your house.");

    return 1;
}

stock ExitPlayerHouse(playerid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (PlayerInsideHouse[playerid] == 0)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You are not inside a house.");
        return 0;
    }

    new houseid = PlayerInsideHouse[playerid] - 1;

    SetPlayerInterior(playerid, 0);
    SetPlayerVirtualWorld(playerid, 0);

    SetPlayerPos(
        playerid,
        HouseX[houseid],
        HouseY[houseid],
        HouseZ[houseid]
    );

    PlayerInsideHouse[playerid] = 0;

    SendClientMessage(playerid, COLOR_GREEN,
        "You exited your house.");

    return 1;
}

stock SellHouse(playerid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    new houseid = GetPlayerOwnedHouse(playerid);

    if (houseid == -1)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You do not own a house.");
        return 0;
    }

    HouseOwned[houseid] = 0;
    HouseOwner[houseid][0] = EOS;

    GivePlayerCash(playerid, HOUSE_PRICE / 2);

    SendClientMessage(playerid, COLOR_GREEN,
        "You sold your house for $25,000.");

    return 1;
}

stock ResetPlayerHouseData(playerid)
{
    PlayerInsideHouse[playerid] = 0;
    return 1;
}

forward NewState_OnHouseCommand(playerid, cmdtext[]);
public NewState_OnHouseCommand(playerid, cmdtext[])
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (!strcmp(cmdtext, "/houseinfo", true))
    {
        new houseid = GetNearestHouse(playerid);

        if (houseid == -1)
        {
            SendClientMessage(playerid, COLOR_RED,
                "You are not near a house.");
            return 1;
        }

        return ShowHouseInformation(playerid, houseid);
    }

    if (!strcmp(cmdtext, "/buyhouse", true))
        return BuyHouse(playerid);

    if (!strcmp(cmdtext, "/houseenter", true))
        return EnterPlayerHouse(playerid);

    if (!strcmp(cmdtext, "/houseexit", true))
        return ExitPlayerHouse(playerid);

    if (!strcmp(cmdtext, "/sellhouse", true))
        return SellHouse(playerid);

    return 0;
}

// END OF PART 9
#define MAX_INVENTORY_SLOTS 10

#define LICENSE_NONE 0
#define LICENSE_DRIVING 1
#define LICENSE_WEAPON 2

#define DIALOG_INVENTORY 1800
#define DIALOG_LICENSE 1801

#define ITEM_NONE 0
#define ITEM_PHONE 1
#define ITEM_BANDAGE 2
#define ITEM_WATER 3
#define ITEM_BREAD 4
#define ITEM_FISH 5

new PlayerInventory[MAX_PLAYERS][MAX_INVENTORY_SLOTS];
new PlayerInventoryAmount[MAX_PLAYERS][MAX_INVENTORY_SLOTS];
new PlayerDrivingLicense[MAX_PLAYERS];
new PlayerWeaponLicense[MAX_PLAYERS];

stock GetItemName(itemid, output[], size)
{
    switch (itemid)
    {
        case ITEM_PHONE: format(output, size, "Mobile Phone");
        case ITEM_BANDAGE: format(output, size, "Bandage");
        case ITEM_WATER: format(output, size, "Water");
        case ITEM_BREAD: format(output, size, "Bread");
        case ITEM_FISH: format(output, size, "Fish");
        default: format(output, size, "Unknown Item");
    }
    return 1;
}

stock FindInventoryItem(playerid, itemid)
{
    for (new i = 0; i < MAX_INVENTORY_SLOTS; i++)
    {
        if (PlayerInventory[playerid][i] == itemid
            && PlayerInventoryAmount[playerid][i] > 0)
        {
            return i;
        }
    }

    return -1;
}

stock GetFreeInventorySlot(playerid)
{
    for (new i = 0; i < MAX_INVENTORY_SLOTS; i++)
    {
        if (PlayerInventory[playerid][i] == ITEM_NONE
            || PlayerInventoryAmount[playerid][i] <= 0)
        {
            return i;
        }
    }

    return -1;
}

stock GivePlayerItem(playerid, itemid, amount)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (itemid <= ITEM_NONE || itemid > ITEM_FISH)
        return 0;

    if (amount <= 0 || amount > 100)
        return 0;

    new slot = FindInventoryItem(playerid, itemid);

    if (slot == -1)
        slot = GetFreeInventorySlot(playerid);

    if (slot == -1)
    {
        SendClientMessage(playerid, COLOR_RED,
            "Your inventory is full.");
        return 0;
    }

    PlayerInventory[playerid][slot] = itemid;
    PlayerInventoryAmount[playerid][slot] += amount;

    SendClientMessage(playerid, COLOR_GREEN,
        "Item added to your inventory.");

    return 1;
}

stock RemovePlayerItem(playerid, itemid, amount)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (amount <= 0)
        return 0;

    new slot = FindInventoryItem(playerid, itemid);

    if (slot == -1
        || PlayerInventoryAmount[playerid][slot] < amount)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You do not have enough of this item.");
        return 0;
    }

    PlayerInventoryAmount[playerid][slot] -= amount;

    if (PlayerInventoryAmount[playerid][slot] <= 0)
    {
        PlayerInventoryAmount[playerid][slot] = 0;
        PlayerInventory[playerid][slot] = ITEM_NONE;
    }

    return 1;
}

stock ShowPlayerInventory(playerid)
{
    new message[768];
    new line[96];
    new itemName[32];
    new count = 0;

    format(message, sizeof(message),
        "YOUR INVENTORY\n\n");

    for (new i = 0; i < MAX_INVENTORY_SLOTS; i++)
    {
        if (PlayerInventory[playerid][i] != ITEM_NONE
            && PlayerInventoryAmount[playerid][i] > 0)
        {
            GetItemName(
                PlayerInventory[playerid][i],
                itemName,
                sizeof(itemName)
            );

            format(line, sizeof(line),
                "%s x%d\n",
                itemName,
                PlayerInventoryAmount[playerid][i]
            );

            strcat(message, line);
            count++;
        }
    }

    if (!count)
        strcat(message, "Your inventory is empty.");

    ShowPlayerDialog(playerid, DIALOG_INVENTORY,
        DIALOG_STYLE_MSGBOX,
        "NEW STATE RP - Inventory",
        message,
        "Close", "");

    return 1;
}

stock UseInventoryItem(playerid, itemid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (!RemovePlayerItem(playerid, itemid, 1))
        return 0;

    switch (itemid)
    {
        case ITEM_BANDAGE:
        {
            new Float:health;
            GetPlayerHealth(playerid, health);

            health += 25.0;

            if (health > 100.0)
                health = 100.0;

            SetPlayerHealth(playerid, health);

            SendClientMessage(playerid, COLOR_GREEN,
                "You used a bandage.");
        }

        case ITEM_WATER:
        {
            PlayerInfo[playerid][pThirst] += 25;

            if (PlayerInfo[playerid][pThirst] > 100)
                PlayerInfo[playerid][pThirst] = 100;

            SendClientMessage(playerid, COLOR_GREEN,
                "You drank water.");
        }

        case ITEM_BREAD:
        {
            PlayerInfo[playerid][pHunger] += 25;

            if (PlayerInfo[playerid][pHunger] > 100)
                PlayerInfo[playerid][pHunger] = 100;

            SendClientMessage(playerid, COLOR_GREEN,
                "You ate bread.");
        }

        case ITEM_PHONE:
        {
            SendClientMessage(playerid, COLOR_WHITE,
                "Your mobile phone is ready to use.");
        }

        case ITEM_FISH:
        {
            SendClientMessage(playerid, COLOR_YELLOW,
                "You can sell fish at a market.");
            GivePlayerItem(playerid, ITEM_FISH, 1);
        }
    }

    return 1;
}

stock ShowPlayerLicenses(playerid)
{
    new message[256];

    format(message, sizeof(message),
        "DRIVING LICENSE: %s\nWEAPON LICENSE: %s",
        PlayerDrivingLicense[playerid] ? "VALID" : "NONE",
        PlayerWeaponLicense[playerid] ? "VALID" : "NONE"
    );

    ShowPlayerDialog(playerid, DIALOG_LICENSE,
        DIALOG_STYLE_MSGBOX,
        "Your Licenses",
        message,
        "Close", "");

    return 1;
}

stock GivePlayerLicense(playerid, licenseid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    switch (licenseid)
    {
        case LICENSE_DRIVING:
        {
            PlayerDrivingLicense[playerid] = 1;

            SendClientMessage(playerid, COLOR_GREEN,
                "You received a driving license.");
        }

        case LICENSE_WEAPON:
        {
            PlayerWeaponLicense[playerid] = 1;

            SendClientMessage(playerid, COLOR_GREEN,
                "You received a weapon license.");
        }

        default:
        {
            return 0;
        }
    }

    return 1;
}

stock ResetPlayerInventory(playerid)
{
    for (new i = 0; i < MAX_INVENTORY_SLOTS; i++)
    {
        PlayerInventory[playerid][i] = ITEM_NONE;
        PlayerInventoryAmount[playerid][i] = 0;
    }

    PlayerDrivingLicense[playerid] = 0;
    PlayerWeaponLicense[playerid] = 0;

    return 1;
}

forward NewState_OnInventoryCommand(playerid, cmdtext[]);
public NewState_OnInventoryCommand(playerid, cmdtext[])
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (!strcmp(cmdtext, "/inventory", true)
        || !strcmp(cmdtext, "/inv", true))
    {
        return ShowPlayerInventory(playerid);
    }

    if (!strcmp(cmdtext, "/licenses", true))
        return ShowPlayerLicenses(playerid);

    if (!strncmp(cmdtext, "/use ", 5, true))
    {
        new itemid = strval(cmdtext[5]);
        return UseInventoryItem(playerid, itemid);
    }

    if (!strcmp(cmdtext, "/use", true))
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "Usage: /use [itemid]");
        SendClientMessage(playerid, COLOR_WHITE,
            "1 Phone | 2 Bandage | 3 Water | 4 Bread | 5 Fish");
        return 1;
    }

    return 0;
}

// END OF PART 10
#define DIALOG_ADMIN_INFO 1900
#define DIALOG_REPORTS 1901

#define ADMIN_HELPER 1
#define ADMIN_MODERATOR 2
#define ADMIN_ADMIN 3
#define ADMIN_SENIOR 4
#define ADMIN_MANAGER 5
#define ADMIN_HEAD 6

#define MAX_REPORTS 50

new ReportCount;
new ReportPlayer[MAX_REPORTS][MAX_PLAYER_NAME + 1];
new ReportText[MAX_REPORTS][144];
new ReportStatus[MAX_REPORTS];

stock GetAdminRankName(level, output[], size)
{
    switch (level)
    {
        case ADMIN_HELPER: format(output, size, "Helper");
        case ADMIN_MODERATOR: format(output, size, "Moderator");
        case ADMIN_ADMIN: format(output, size, "Administrator");
        case ADMIN_SENIOR: format(output, size, "Senior Administrator");
        case ADMIN_MANAGER: format(output, size, "Manager");
        case ADMIN_HEAD: format(output, size, "Head Administrator");
        default: format(output, size, "Player");
    }
    return 1;
}

stock IsPlayerAdminLevel(playerid, level)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    return (PlayerInfo[playerid][pAdmin] >= level);
}

stock SendAdminMessage(color, message[])
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (IsPlayerConnected(i)
            && PlayerInfo[i][pLoggedIn]
            && PlayerInfo[i][pAdmin] >= ADMIN_HELPER)
        {
            SendClientMessage(i, color, message);
        }
    }

    return 1;
}

stock ShowAdminInformation(playerid)
{
    if (!IsPlayerAdminLevel(playerid, ADMIN_HELPER))
    {
        SendClientMessage(playerid, COLOR_RED,
            "You do not have administrator permissions.");
        return 0;
    }

    new rankName[40];
    new message[512];

    GetAdminRankName(
        PlayerInfo[playerid][pAdmin],
        rankName,
        sizeof(rankName)
    );

    format(message, sizeof(message),
        "ADMINISTRATOR PANEL\n\nYour rank: %s\n\n/announce [message]\n/kick [playerid] [reason]\n/ban [playerid] [reason]\n/setadmin [playerid] [level]\n/goto [playerid]\n/gethere [playerid]\n/freeze [playerid]\n/unfreeze [playerid]\n/reports",
        rankName
    );

    ShowPlayerDialog(playerid, DIALOG_ADMIN_INFO,
        DIALOG_STYLE_MSGBOX,
        "NEW STATE RP - Admin",
        message,
        "Close", "");

    return 1;
}

stock SubmitPlayerReport(playerid, report[])
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (!strlen(report))
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "Usage: /report [reason]");
        return 0;
    }

    if (ReportCount >= MAX_REPORTS)
    {
        SendClientMessage(playerid, COLOR_RED,
            "The report list is full. Try again later.");
        return 0;
    }

    GetPlayerName(
        playerid,
        ReportPlayer[ReportCount],
        MAX_PLAYER_NAME + 1
    );

    format(
        ReportText[ReportCount],
        sizeof(ReportText[]),
        "%s",
        report
    );

    ReportStatus[ReportCount] = 0;
    ReportCount++;

    SendClientMessage(playerid, COLOR_GREEN,
        "Your report has been submitted.");

    new message[192];

    format(message, sizeof(message),
        "[REPORT] %s submitted a report.",
        ReportPlayer[ReportCount - 1]
    );

    SendAdminMessage(COLOR_YELLOW, message);

    return 1;
}

stock ShowPlayerReports(playerid)
{
    if (!IsPlayerAdminLevel(playerid, ADMIN_HELPER))
        return 0;

    new message[2048];
    new line[192];

    format(message, sizeof(message),
        "PLAYER REPORTS\n\n");

    if (ReportCount == 0)
    {
        strcat(message, "There are no reports.");
    }
    else
    {
        for (new i = 0; i < ReportCount; i++)
        {
            format(line, sizeof(line),
                "%d. %s: %s [%s]\n",
                i + 1,
                ReportPlayer[i],
                ReportText[i],
                ReportStatus[i] ? "Handled" : "Open"
            );

            strcat(message, line);
        }
    }

    ShowPlayerDialog(playerid, DIALOG_REPORTS,
        DIALOG_STYLE_MSGBOX,
        "Admin Reports",
        message,
        "Close", "");

    return 1;
}

stock AdminKickPlayer(playerid, targetid, reason[])
{
    if (!IsPlayerAdminLevel(playerid, ADMIN_MODERATOR))
        return 0;

    if (!IsPlayerConnected(targetid)
        || !PlayerInfo[targetid][pLoggedIn])
        return 0;

    if (targetid == playerid)
        return 0;

    if (PlayerInfo[targetid][pAdmin]
        >= PlayerInfo[playerid][pAdmin])
    {
        SendClientMessage(playerid, COLOR_RED,
            "You cannot punish an equal or higher administrator.");
        return 0;
    }

    new message[192];
    new adminName[MAX_PLAYER_NAME + 1];

    GetPlayerName(playerid, adminName, sizeof(adminName));

    format(message, sizeof(message),
        "Administrator %s kicked you. Reason: %s",
        adminName, reason);

    SendClientMessage(targetid, COLOR_RED, message);

    format(message, sizeof(message),
        "[ADMIN] %s kicked player ID %d. Reason: %s",
        adminName, targetid, reason);

    SendAdminMessage(COLOR_YELLOW, message);

    Kick(targetid);
    return 1;
}

stock AdminBanPlayer(playerid, targetid, reason[])
{
    if (!IsPlayerAdminLevel(playerid, ADMIN_ADMIN))
        return 0;

    if (!IsPlayerConnected(targetid)
        || !PlayerInfo[targetid][pLoggedIn])
        return 0;

    if (targetid == playerid)
        return 0;

    if (PlayerInfo[targetid][pAdmin]
        >= PlayerInfo[playerid][pAdmin])
    {
        SendClientMessage(playerid, COLOR_RED,
            "You cannot ban an equal or higher administrator.");
        return 0;
    }

    new message[192];
    new adminName[MAX_PLAYER_NAME + 1];

    GetPlayerName(playerid, adminName, sizeof(adminName));

    format(message, sizeof(message),
        "You have been banned. Reason: %s", reason);

    SendClientMessage(targetid, COLOR_RED, message);

    format(message, sizeof(message),
        "[ADMIN] %s banned player ID %d. Reason: %s",
        adminName, targetid, reason);

    SendAdminMessage(COLOR_RED, message);

    Ban(targetid);
    return 1;
}

stock AdminSetPlayerLevel(playerid, targetid, level)
{
    if (!IsPlayerAdminLevel(playerid, ADMIN_HEAD))
        return 0;

    if (!IsPlayerConnected(targetid)
        || !PlayerInfo[targetid][pLoggedIn])
        return 0;

    if (targetid == playerid || level < 0 || level > ADMIN_HEAD)
    {
        SendClientMessage(playerid, COLOR_RED,
            "Invalid target or administrator level.");
        return 0;
    }

    if (PlayerInfo[targetid][pAdmin]
        >= PlayerInfo[playerid][pAdmin])
    {
        SendClientMessage(playerid, COLOR_RED,
            "You cannot change an equal or higher administrator.");
        return 0;
    }

    PlayerInfo[targetid][pAdmin] = level;

    SendClientMessage(playerid, COLOR_GREEN,
        "Administrator level updated.");

    SendClientMessage(targetid, COLOR_YELLOW,
        "Your administrator level has been changed.");

    return 1;
}

stock AdminGoToPlayer(playerid, targetid)
{
    if (!IsPlayerAdminLevel(playerid, ADMIN_MODERATOR))
        return 0;

    if (!IsPlayerConnected(targetid)
        || !PlayerInfo[targetid][pLoggedIn])
        return 0;

    new Float:x, Float:y, Float:z;

    GetPlayerPos(targetid, x, y, z);

    SetPlayerInterior(
        playerid, GetPlayerInterior(targetid)
    );

    SetPlayerVirtualWorld(
        playerid, GetPlayerVirtualWorld(targetid)
    );

    SetPlayerPos(playerid, x + 1.0, y, z);

    SendClientMessage(playerid, COLOR_GREEN,
        "You teleported to the player.");

    return 1;
}

stock AdminBringPlayer(playerid, targetid)
{
    if (!IsPlayerAdminLevel(playerid, ADMIN_MODERATOR))
        return 0;

    if (!IsPlayerConnected(targetid)
        || !PlayerInfo[targetid][pLoggedIn])
        return 0;

    new Float:x, Float:y, Float:z;

    GetPlayerPos(playerid, x, y, z);

    SetPlayerInterior(
        targetid, GetPlayerInterior(playerid)
    );

    SetPlayerVirtualWorld(
        targetid, GetPlayerVirtualWorld(playerid)
    );

    SetPlayerPos(targetid, x + 1.0, y, z);

    SendClientMessage(playerid, COLOR_GREEN,
        "Player teleported to you.");

    SendClientMessage(targetid, COLOR_YELLOW,
        "An administrator teleported you.");

    return 1;
}

stock AdminFreezePlayer(playerid, targetid, bool:freeze)
{
    if (!IsPlayerAdminLevel(playerid, ADMIN_MODERATOR))
        return 0;

    if (!IsPlayerConnected(targetid)
        || !PlayerInfo[targetid][pLoggedIn])
        return 0;

    TogglePlayerControllable(targetid, !freeze);

    SendClientMessage(targetid,
        freeze ? COLOR_RED : COLOR_GREEN,
        freeze ? "You have been frozen by an administrator."
               : "You have been unfrozen.");

    return 1;
}

forward NewState_OnAdminCommand(playerid, cmdtext[]);
public NewState_OnAdminCommand(playerid, cmdtext[])
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (!strcmp(cmdtext, "/admin", true)
        || !strcmp(cmdtext, "/adminhelp", true))
        return ShowAdminInformation(playerid);

    if (!strcmp(cmdtext, "/reports", true))
        return ShowPlayerReports(playerid);

    if (!strncmp(cmdtext, "/report ", 8, true))
        return SubmitPlayerReport(playerid, cmdtext[8]);

    if (!strcmp(cmdtext, "/report", true))
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "Usage: /report [reason]");
        return 1;
    }

    if (!strncmp(cmdtext, "/announce ", 10, true))
    {
        if (!IsPlayerAdminLevel(playerid, ADMIN_ADMIN))
            return 0;

        new message[144];

        format(message, sizeof(message),
            "[SERVER ANNOUNCEMENT] %s", cmdtext[10]);

        SendClientMessageToAll(COLOR_YELLOW, message);
        return 1;
    }

    if (!strncmp(cmdtext, "/kick ", 6, true))
    {
        if (!IsPlayerAdminLevel(playerid, ADMIN_MODERATOR))
            return 0;

        new targetid = strval(cmdtext[6]);
        new reason[96];

        new position = strfind(cmdtext[6], " ", true);

        if (position == -1)
            return 1;

        format(reason, sizeof(reason),
            "%s", cmdtext[7 + position]);

        return AdminKickPlayer(playerid, targetid, reason);
    }

    if (!strncmp(cmdtext, "/ban ", 5, true))
    {
        if (!IsPlayerAdminLevel(playerid, ADMIN_ADMIN))
            return 0;

        new targetid = strval(cmdtext[5]);
        new reason[96];

        new position = strfind(cmdtext[5], " ", true);

        if (position == -1)
            return 1;

        format(reason, sizeof(reason),
            "%s", cmdtext[6 + position]);

        return AdminBanPlayer(playerid, targetid, reason);
    }

    if (!strncmp(cmdtext, "/setadmin ", 10, true))
    {
        if (!IsPlayerAdminLevel(playerid, ADMIN_HEAD))
            return 0;

        new targetid = strval(cmdtext[10]);
        new position = strfind(cmdtext[10], " ", true);

        if (position == -1)
            return 1;

        new level = strval(cmdtext[11 + position]);

        return AdminSetPlayerLevel(playerid, targetid, level);
    }

    if (!strncmp(cmdtext, "/goto ", 6, true))
        return AdminGoToPlayer(playerid, strval(cmdtext[6]));

    if (!strncmp(cmdtext, "/gethere ", 9, true))
        return AdminBringPlayer(playerid, strval(cmdtext[9]));

    if (!strncmp(cmdtext, "/freeze ", 8, true))
        return AdminFreezePlayer(playerid, strval(cmdtext[8]), true);

    if (!strncmp(cmdtext, "/unfreeze ", 10, true))
        return AdminFreezePlayer(playerid, strval(cmdtext[10]), false);

    return 0;
}

// END OF PART 11
#define DIALOG_MOBILE_MENU 2000
#define DIALOG_STATS 2001

new PlayerPhoneOpen[MAX_PLAYERS];
new PlayerDuty[MAX_PLAYERS];

stock ShowMobileMenu(playerid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    ShowPlayerDialog(playerid, DIALOG_MOBILE_MENU,
        DIALOG_STYLE_LIST,
        "NEW STATE RP - Mobile Phone",
        "My Character\nMy Inventory\nMy Job\nMy Faction\nMy Bank\nMy Licenses\nServer Information",
        "Select", "Close");

    PlayerPhoneOpen[playerid] = 1;
    return 1;
}

stock ShowPlayerStatistics(playerid)
{
    new message[512];

    format(message, sizeof(message),
        "CHARACTER STATISTICS\n\nLevel: %d\nExperience: %d\nCash: $%d\nBank: $%d\nKills: %d\nDeaths: %d\nPlayed Time: %d seconds\nHunger: %d/100\nThirst: %d/100\nWanted Level: %d/6",
        PlayerInfo[playerid][pLevel],
        PlayerInfo[playerid][pExperience],
        PlayerInfo[playerid][pMoney],
        PlayerInfo[playerid][pBankMoney],
        PlayerInfo[playerid][pKills],
        PlayerInfo[playerid][pDeaths],
        PlayerInfo[playerid][pPlayedSeconds],
        PlayerInfo[playerid][pHunger],
        PlayerInfo[playerid][pThirst],
        PlayerInfo[playerid][pWantedLevel]
    );

    ShowPlayerDialog(playerid, DIALOG_STATS,
        DIALOG_STYLE_MSGBOX,
        "NEW STATE RP - Statistics",
        message,
        "Close", "");

    return 1;
}

stock SendLocalRoleplayMessage(playerid, message[])
{
    new playerName[MAX_PLAYER_NAME + 1];
    new output[192];

    GetPlayerName(playerid, playerName, sizeof(playerName));

    format(output, sizeof(output),
        "%s says: %s", playerName, message);

    new Float:x, Float:y, Float:z;
    GetPlayerPos(playerid, x, y, z);

    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!IsPlayerConnected(i)
            || !PlayerInfo[i][pLoggedIn])
            continue;

        if (GetPlayerInterior(i) != GetPlayerInterior(playerid)
            || GetPlayerVirtualWorld(i) != GetPlayerVirtualWorld(playerid))
            continue;

        if (GetPlayerDistanceFromPoint(i, x, y, z) <= 20.0)
        {
            SendClientMessage(i, COLOR_WHITE, output);
        }
    }

    return 1;
}

stock SendMeAction(playerid, message[])
{
    new playerName[MAX_PLAYER_NAME + 1];
    new output[192];

    GetPlayerName(playerid, playerName, sizeof(playerName));

    format(output, sizeof(output),
        "* %s %s", playerName, message);

    new Float:x, Float:y, Float:z;
    GetPlayerPos(playerid, x, y, z);

    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!IsPlayerConnected(i)
            || !PlayerInfo[i][pLoggedIn])
            continue;

        if (GetPlayerInterior(i) != GetPlayerInterior(playerid)
            || GetPlayerVirtualWorld(i) != GetPlayerVirtualWorld(playerid))
            continue;

        if (GetPlayerDistanceFromPoint(i, x, y, z) <= 20.0)
        {
            SendClientMessage(i, COLOR_PURPLE, output);
        }
    }

    return 1;
}

stock SendDoAction(playerid, message[])
{
    new playerName[MAX_PLAYER_NAME + 1];
    new output[192];

    GetPlayerName(playerid, playerName, sizeof(playerName));

    format(output, sizeof(output),
        "* %s %s", playerName, message);

    new Float:x, Float:y, Float:z;
    GetPlayerPos(playerid, x, y, z);

    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!IsPlayerConnected(i)
            || !PlayerInfo[i][pLoggedIn])
            continue;

        if (GetPlayerInterior(i) != GetPlayerInterior(playerid)
            || GetPlayerVirtualWorld(i) != GetPlayerVirtualWorld(playerid))
            continue;

        if (GetPlayerDistanceFromPoint(i, x, y, z) <= 20.0)
        {
            SendClientMessage(i, COLOR_YELLOW, output);
        }
    }

    return 1;
}

stock ShowServerInformation(playerid)
{
    new message[256];

    format(message, sizeof(message),
        "%s\nVersion: %s\nPlayers Online: %d/%d\n\nWelcome to NEW STATE RP!",
        SERVER_NAME,
        SERVER_VERSION,
        GetServerPlayers(),
        MAX_PLAYERS
    );

    ShowPlayerDialog(playerid, DIALOG_STATS,
        DIALOG_STYLE_MSGBOX,
        "Server Information",
        message,
        "Close", "");

    return 1;
}

stock TogglePlayerDuty(playerid)
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (PlayerInfo[playerid][pFaction] == FACTION_NONE)
    {
        SendClientMessage(playerid, COLOR_RED,
            "You need to be in a faction to use duty.");
        return 0;
    }

    PlayerDuty[playerid] = !PlayerDuty[playerid];

    if (PlayerDuty[playerid])
    {
        SendClientMessage(playerid, COLOR_GREEN,
            "You are now on faction duty.");
    }
    else
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "You are now off faction duty.");
    }

    return 1;
}

stock ResetRoleplayData(playerid)
{
    PlayerPhoneOpen[playerid] = 0;
    PlayerDuty[playerid] = 0;
    return 1;
}

forward NewState_OnMobileDialog(playerid, dialogid, response, listitem, inputtext[]);
public NewState_OnMobileDialog(playerid, dialogid, response, listitem, inputtext[])
{
    if (dialogid == DIALOG_MOBILE_MENU)
    {
        PlayerPhoneOpen[playerid] = 0;

        if (!response)
            return 1;

        switch (listitem)
        {
            case 0: return ShowCharacterInformation(playerid);
            case 1: return ShowPlayerInventory(playerid);
            case 2: return ShowPlayerJob(playerid);
            case 3: return ShowFactionInformation(playerid);
            case 4: return ShowBankMenu(playerid);
            case 5: return ShowPlayerLicenses(playerid);
            case 6: return ShowServerInformation(playerid);
        }

        return 1;
    }

    return 0;
}

forward NewState_OnRoleplayCommand(playerid, cmdtext[]);
public NewState_OnRoleplayCommand(playerid, cmdtext[])
{
    if (!IsPlayerLoggedIn(playerid))
        return 0;

    if (!strcmp(cmdtext, "/phone", true)
        || !strcmp(cmdtext, "/mobile", true))
    {
        return ShowMobileMenu(playerid);
    }

    if (!strcmp(cmdtext, "/stats", true))
        return ShowPlayerStatistics(playerid);

    if (!strcmp(cmdtext, "/duty", true))
        return TogglePlayerDuty(playerid);

    if (!strcmp(cmdtext, "/me", true))
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "Usage: /me [action]");
        return 1;
    }

    if (!strncmp(cmdtext, "/me ", 4, true))
        return SendMeAction(playerid, cmdtext[4]);

    if (!strcmp(cmdtext, "/do", true))
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "Usage: /do [description]");
        return 1;
    }

    if (!strncmp(cmdtext, "/do ", 4, true))
        return SendDoAction(playerid, cmdtext[4]);

    if (!strcmp(cmdtext, "/say", true))
    {
        SendClientMessage(playerid, COLOR_YELLOW,
            "Usage: /say [message]");
        return 1;
    }

    if (!strncmp(cmdtext, "/say ", 5, true))
        return SendLocalRoleplayMessage(playerid, cmdtext[5]);

    return 0;
}

// END OF PART 12
