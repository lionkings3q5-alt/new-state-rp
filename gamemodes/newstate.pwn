
#include <a_samp>
#include <a_mysql>

// ========================================
// NEW STATE RP - MAIN GAMEMODE
// SA-MP 0.3.7
// MySQL R41-4
// ========================================

// DATABASE SETTINGS
#define MYSQL_HOST       "YOUR_MYSQL_HOST"
#define MYSQL_USER       "YOUR_MYSQL_USERNAME"
#define MYSQL_PASSWORD   "YOUR_MYSQL_PASSWORD"
#define MYSQL_DATABASE   "YOUR_MYSQL_DATABASE"

new MySQL:g_SQL = MYSQL_INVALID_HANDLE;

main()
{
    print(" ");
    print("================================");
    print("       NEW STATE RP");
    print("       Gamemode Starting");
    print("================================");
    print(" ");
}

public OnGameModeInit()
{
    SetGameModeText("New State RP | Mobile");

    // Server settings
    ShowPlayerMarkers(PLAYER_MARKERS_MODE_GLOBAL);
    ShowNameTags(1);
    SetNameTagDrawDistance(30.0);
    SetWorldTime(12);
    SetWeather(10);

    // Default player class
    AddPlayerClass(
        0,
        1481.0, -1771.0, 18.8,
        90.0,
        0, 0, 0, 0, 0, 0
    );

    // Connect to MySQL
    print("[MYSQL] Connecting to database...");

    g_SQL = mysql_connect(
        MYSQL_HOST,
        MYSQL_USER,
        MYSQL_PASSWORD,
        MYSQL_DATABASE
    );

    if (mysql_errno(g_SQL) != 0)
    {
        print("[MYSQL] Database connection failed!");
    }
    else
    {
        print("[MYSQL] Database connected successfully!");

        mysql_tquery(g_SQL,
            "CREATE TABLE IF NOT EXISTS `accounts` (\
            `id` INT NOT NULL AUTO_INCREMENT,\
            `username` VARCHAR(24) NOT NULL,\
            `password_hash` VARCHAR(255) NOT NULL,\
            `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,\
            PRIMARY KEY (`id`),\
            UNIQUE KEY `username` (`username`)\
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;"
        );
    }

    print("[NEW STATE RP] Gamemode loaded!");

    return 1;
}

public OnGameModeExit()
{
    if (g_SQL != MYSQL_INVALID_HANDLE)
    {
        mysql_close(g_SQL);
    }

    print("[NEW STATE RP] Gamemode stopped!");

    return 1;
}

public OnPlayerConnect(playerid)
{
    SendClientMessage(
        playerid,
        0x00BFFFFF,
        "Welcome to New State RP!"
    );

    SendClientMessage(
        playerid,
        0xFFFFFFFF,
        "The server is currently under development."
    );

    return 1;
}

public OnPlayerDisconnect(playerid, reason)
{
    return 1;
}

public OnPlayerRequestClass(playerid, classid)
{
    SetPlayerCameraPos(playerid,
        1484.0, -1765.0, 25.0
    );

    SetPlayerCameraLookAt(playerid,
        1481.0, -1771.0, 18.8
    );

    return 1;
}

public OnPlayerSpawn(playerid)
{
    SetPlayerPos(playerid,
        1481.0, -1771.0, 18.8
    );

    SetPlayerFacingAngle(playerid, 90.0);
    SetPlayerInterior(playerid, 0);
    SetPlayerVirtualWorld(playerid, 0);
    SetPlayerHealth(playerid, 100.0);
    SetPlayerArmour(playerid, 0.0);

    return 1;
}
