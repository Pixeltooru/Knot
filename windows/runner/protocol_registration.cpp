#include "protocol_registration.h"
#include <windows.h>
#include <string>

// Регистрация протокола knot:// в реестре Windows
bool RegisterKnotProtocol() {
    HKEY hKey;
    DWORD dwDisposition;
    
    // Создаем ключ для протокола knot
    std::string protocolKey = "Software\\Classes\\knot";
    LONG result = RegCreateKeyExA(
        HKEY_CURRENT_USER,
        protocolKey.c_str(),
        0,
        NULL,
        REG_OPTION_NON_VOLATILE,
        KEY_WRITE,
        NULL,
        &hKey,
        &dwDisposition
    );
    
    if (result != ERROR_SUCCESS) {
        return false;
    }
    
    // Устанавливаем описание протокола
    const char* description = "URL:KNOT Protocol";
    RegSetValueExA(hKey, NULL, 0, REG_SZ, (LPBYTE)description, static_cast<DWORD>(strlen(description) + 1));
    
    // Устанавливаем флаги протокола
    DWORD protocolFlags = 0x00000002; // URL_PROTOCOL
    RegSetValueExA(hKey, "URL Protocol", 0, REG_DWORD, (LPBYTE)&protocolFlags, sizeof(DWORD));
    
    RegCloseKey(hKey);
    
    // Создаем ключ для команды
    std::string commandKey = protocolKey + "\\shell\\open\\command";
    result = RegCreateKeyExA(
        HKEY_CURRENT_USER,
        commandKey.c_str(),
        0,
        NULL,
        REG_OPTION_NON_VOLATILE,
        KEY_WRITE,
        NULL,
        &hKey,
        &dwDisposition
    );
    
    if (result != ERROR_SUCCESS) {
        return false;
    }
    
    // Получаем путь к исполняемому файлу
    char exePath[MAX_PATH];
    GetModuleFileNameA(NULL, exePath, MAX_PATH);
    
    // Формируем команду для запуска
    std::string command = "\"" + std::string(exePath) + "\" \"%1\"";
    RegSetValueExA(hKey, NULL, 0, REG_SZ, (LPBYTE)command.c_str(), static_cast<DWORD>(command.length() + 1));
    
    RegCloseKey(hKey);
    
    return true;
}

// Удаление регистрации протокола
bool UnregisterKnotProtocol() {
    std::string protocolKey = "Software\\Classes\\knot";
    
    LONG result = RegDeleteTreeA(HKEY_CURRENT_USER, protocolKey.c_str());
    
    return result == ERROR_SUCCESS || result == ERROR_FILE_NOT_FOUND;
}

// Проверка регистрации протокола
bool IsKnotProtocolRegistered() {
    HKEY hKey;
    std::string protocolKey = "Software\\Classes\\knot";
    
    LONG result = RegOpenKeyExA(
        HKEY_CURRENT_USER,
        protocolKey.c_str(),
        0,
        KEY_READ,
        &hKey
    );
    
    if (result == ERROR_SUCCESS) {
        RegCloseKey(hKey);
        return true;
    }
    
    return false;
}
