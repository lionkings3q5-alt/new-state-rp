
#include <a_samp>
#include <a_mysql>

// ========================================
// NEW STATE RP
// ACCOUNT REGISTRATION AND LOGIN
// SA-MP 0.3.7 | MySQL R41-4
// ========================================

// KEEP REAL CREDENTIALS PRIVATE
#define MYSQL_HOST       "YOUR_MYSQL_HOST"
#define MYSQL_USER       "YOUR_MYSQL_USERNAME"
#define MYSQL_PASSWORD   "YOUR_MYSQL_PASSWORD"
#define MYSQL_DATABASE   "YOUR_MYSQL_DATABASE"

#define DIALOG_REGISTER 1000
#define DIALOG_LOGIN    1001

new MySQL:g_SQL = MYSQL_INVALID_HANDLE;

enum E_PLAYER_DATA
{
    bool:pLoggedIn,
    pPasswordHash[65],
    pSalt[17],
    pMoney,
    pScore,
    pSkin,
    Float:pX,
    Float:pY,
    Float:pZ
};

new PlayerInfo[MAX_PLAYERS][E_PLAYER_DATA];

forward OnAccountCheck(playerid);
forward OnAccountRegister(playerid);

main()
{
    print(" ");
    print("================================");
    print("          NEW STATE RP");
    print("       Gamemode Starting");
    print("================================");
    print(" ");
}

public OnGameModeInit()
{
    SetGameModeText("New State RP | Mobile");

    ShowPlayerMarkers(PLAYER_MARKERS_MODE_GLOBAL);
    ShowNameTags(1);
    SetNameTagDrawDistance(30.0);
    SetWorldTime(12);
    SetWeather(10);

    AddPlayerClass(
        0,
        1481.0, -1771.0, 18.8,
        90.0,
        0, 0, 0, 0, 0, 0
    );

    print("[MYSQL] Connecting to database...");

    g_SQL = mysql_connect(
        MYSQL_HOST,
        MYSQL_USER,
        MYSQL_PASSWORD,
        MYSQL_DATABASE
    );

    if (g_SQL == MYSQL_INVALID_HANDLE || mysql_errno(g_SQL) != 0)
    {
        print("[MYSQL] Database connection failed!");
    }
    else
    {
        print("[MYSQL] Database connected successfully!");
    }

    print("[NEW STATE RP] Gamemode loaded!");
    return 1;
}

public OnGameModeExit()
{
    if (g_SQL != MYSQL_INVALID_HANDLE)
    {
        mysql_close(g_SQL);
        g_SQL = MYSQL_INVALID_HANDLE;
    }

    return 1;
}

public OnPlayerConnect(playerid)
{
    PlayerInfo[playerid][pLoggedIn] = false;

    if (g_SQL == MYSQL_INVALID_HANDLE)
    {
        Kick(playerid);
        return 1;
    }

    new name[MAX_PLAYER_NAME];
    new query[256];

    GetPlayerName(playerid, name, sizeof(name));

    mysql_format(
        g_SQL,
        query,
        sizeof(query),
        "SELECT * FROM accounts WHERE username = '%e' LIMIT 1",
        name
    );

    mysql_tquery(
        g_SQL,
        query,
        "OnAccountCheck",
        "i",
        playerid
    );

    return 1;
}

public OnAccountCheck(playerid)
{
    if (!IsPlayerConnected(playerid)) return 1;

    if (cache_num_rows() > 0)
    {
        cache_get_value_name(
            0, "password_hash",
            PlayerInfo[playerid][pPasswordHash],
            65
        );

        cache_get_value_name(
            0, "salt",
            PlayerInfo[playerid][pSalt],
            17
        );

        cache_get_value_name_int(
            0, "money",
            PlayerInfo[playerid][pMoney]
        );

        cache_get_value_name_int(
            0, "score",
            PlayerInfo[playerid][pScore]
        );

        cache_get_value_name_int(
            0, "skin",
            PlayerInfo[playerid][pSkin]
        );

        cache_get_value_name_float(
            0, "pos_x",
            PlayerInfo[playerid][pX]
        );

        cache_get_value_name_float(
            0, "pos_y",
            PlayerInfo[playerid][pY]
        );

        cache_get_value_name_float(
            0, "pos_z",
            PlayerInfo[playerid][pZ]
        );

        ShowPlayerDialog(
            playerid,
            DIALOG_LOGIN,
            DIALOG_STYLE_PASSWORD,
            "New State RP - Login",
            "Welcome back!\nEnter your account password:",
            "Login",
            "Quit"
        );
    }
    else
    {
        ShowPlayerDialog(
            playerid,
            DIALOG_REGISTER,
            DIALOG_STYLE_PASSWORD,
            "New State RP - Register",
            "Welcome to New State RP!\nCreate your account password:",
            "Register",
            "Quit"
        );
    }

    return 1;
}

public OnDialogResponse(
    playerid,
    dialogid,
    response,
    listitem,
    inputtext[]
)
{
    if (dialogid == DIALOG_REGISTER)
    {
        if (!response)
        {
            Kick(playerid);
            return 1;
        }

        if (strlen(inputtext) < 6)
        {
            ShowPlayerDialog(
                playerid,
                DIALOG_REGISTER,
                DIALOG_STYLE_PASSWORD,
                "New State RP - Register",
                "Password must have at least 6 characters:",
                "Register",
                "Quit"
            );
            return 1;
        }

        new const saltChars[] =
            "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";

        for (new i = 0; i < 16; i++)
        {
            PlayerInfo[playerid][pSalt][i] =
                saltChars[random(sizeof(saltChars) - 1)];
        }

        PlayerInfo[playerid][pSalt][16] = EOS;

        SHA256_PassHash(
            inputtext,
            PlayerInfo[playerid][pSalt],
            PlayerInfo[playerid][pPasswordHash],
            65
        );

        new name[MAX_PLAYER_NAME];
        new query[1024];

        GetPlayerName(playerid, name, sizeof(name));

        PlayerInfo[playerid][pMoney] = 5000;
        PlayerInfo[playerid][pScore] = 0;
        PlayerInfo[playerid][pSkin] = 0;

        PlayerInfo[playerid][pX] = 1481.0;
        PlayerInfo[playerid][pY] = -1771.0;
        PlayerInfo[playerid][pZ] = 18.8;

        mysql_format(
            g_SQL,
            query,
            sizeof(query),
            "INSERT INTO accounts (username, password_hash, salt, money, score, skin, pos_x, pos_y, pos_z) VALUES ('%e', '%e', '%e', 5000, 0, 0, 1481.0, -1771.0, 18.8)",
            name,
            PlayerInfo[playerid][pPasswordHash],
            PlayerInfo[playerid][pSalt]
        );

        mysql_tquery(
            g_SQL,
            query,
            "OnAccountRegister",
            "i",
            playerid
        );

        return 1;
    }

    if (dialogid == DIALOG_LOGIN)
    {
        if (!response)
        {
            Kick(playerid);
            return 1;
        }

        new enteredHash[65];

        SHA256_PassHash(
            inputtext,
            PlayerInfo[playerid][pSalt],
            enteredHash,
            sizeof(enteredHash)
        );

        if (strcmp(
            enteredHash,
            PlayerInfo[playerid][pPasswordHash],
            false
        ) != 0)
        {
            ShowPlayerDialog(
                playerid,
                DIALOG_LOGIN,
                DIALOG_STYLE_PASSWORD,
                "New State RP - Login",
                "Incorrect password!\nTry again:",
                "Login",
                "Quit"
            );

            return 1;
        }

        PlayerInfo[playerid][pLoggedIn] = true;

        SendClientMessage(
            playerid,
            0x00FF00FF,
            "Successfully logged in to New State RP!"
        );

        SpawnPlayer(playerid);
        return 1;
    }

    return 0;
}

public OnAccountRegister(playerid)
{
    if (!IsPlayerConnected(playerid)) return 1;

    if (cache_affected_rows() == 0)
    {
        SendClientMessage(
            playerid,
            0xFF0000FF,
            "Registration failed. Please reconnect and try again."
        );
        Kick(playerid);
        return 1;
    }

    PlayerInfo[playerid][pLoggedIn] = true;

    SendClientMessage(
        playerid,
        0x00FF00FF,
        "Your New State RP account was created!"
    );

    SpawnPlayer(playerid);
    return 1;
}

public OnPlayerSpawn(playerid)
{
    if (!PlayerInfo[playerid][pLoggedIn])
    {
        return 1;
    }

    SetPlayerPos(
        playerid,
        PlayerInfo[playerid][pX],
        PlayerInfo[playerid][pY],
        PlayerInfo[playerid][pZ]
    );

    SetPlayerFacingAngle(playerid, 90.0);
    SetPlayerInterior(playerid, 0);
    SetPlayerVirtualWorld(playerid, 0);

    SetPlayerHealth(playerid, 100.0);
    SetPlayerArmour(playerid, 0.0);

    SetPlayerSkin(playerid, PlayerInfo[playerid][pSkin]);

    ResetPlayerMoney(playerid);
    GivePlayerMoney(playerid, PlayerInfo[playerid][pMoney]);
    SetPlayerScore(playerid, PlayerInfo[playerid][pScore]);

    return 1;
}

public OnPlayerDisconnect(playerid, reason)
{
    if (
        PlayerInfo[playerid][pLoggedIn]
        && g_SQL != MYSQL_INVALID_HANDLE
    )
    {
        new query[512];
        new name[MAX_PLAYER_NAME];
        new Float:x, Float:y, Float:z;

        GetPlayerName(playerid, name, sizeof(name));
        GetPlayerPos(playerid, x, y, z);

        mysql_format(
            g_SQL,
            query,
            sizeof(query),
            "UPDATE accounts SET money = %d, score = %d, skin = %d, pos_x = %f, pos_y = %f, pos_z = %f WHERE username = '%e'",
            GetPlayerMoney(playerid),
            GetPlayerScore(playerid),
            GetPlayerSkin(playerid),
            x, y, z,
            name
        );

        mysql_tquery(g_SQL, query);
    }

    return 1;
}

public OnPlayerRequestClass(playerid, classid)
{
    SetPlayerCameraPos(playerid, 1484.0, -1765.0, 25.0);
    SetPlayerCameraLookAt(playerid, 1481.0, -1771.0, 18.8);

    return 1;
}
