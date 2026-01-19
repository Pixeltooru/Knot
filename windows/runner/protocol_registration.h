#ifndef PROTOCOL_REGISTRATION_H_
#define PROTOCOL_REGISTRATION_H_

#include <windows.h>

// Регистрация протокола knot:// в реестре Windows
bool RegisterKnotProtocol();

// Удаление регистрации протокола
bool UnregisterKnotProtocol();

// Проверка регистрации протокола
bool IsKnotProtocolRegistered();

#endif  // PROTOCOL_REGISTRATION_H_
