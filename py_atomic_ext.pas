{
  Модуль для кроссплатформенных атомарных операций в CPython.

  Этот модуль предоставляет функции для выполнения атомарных операций,
  которые являются критически важными для обеспечения потокобезопасности
  в сборках Python без Global Interpreter Lock (GIL).

  Целевая версия Python: 3.14
}
{$mode objfpc}
{$I config.inc}

unit py_atomic_ext;

interface

uses
  ctypes, python;

var
  {
    Атомарно загружает значение `uint8_t` из `addr`.
    Использует `relaxed memory ordering`.
  }
  _Py_atomic_load_uint8_relaxed: function(addr: Puint8_t): uint8_t; cdecl;

  {
    Атомарно загружает значение `uintptr_t` из `addr`.
    Использует `relaxed memory ordering`.
  }
  _Py_atomic_load_uintptr_relaxed: function(addr: puintptr_t): uintptr_t; cdecl;

  {
    Атомарно загружает значение `Py_ssize_t` из `addr`.
    Использует `relaxed memory ordering`.
  }
  _Py_atomic_load_ssize_relaxed: function(addr: PPy_ssize_t): Py_ssize_t; cdecl;

  {
    Атомарно сохраняет значение `v` в `addr`.
    Использует `relaxed memory ordering`.
  }
  _Py_atomic_store_uint8_relaxed: procedure(addr: Puint8_t; v: uint8_t); cdecl;

  {
    Атомарно сохраняет значение `v` в `addr`.
    Использует `relaxed memory ordering`.
  }
  _Py_atomic_store_uintptr_relaxed: procedure(addr: puintptr_t; v: uintptr_t); cdecl;

  {
    Атомарно сохраняет значение `v` в `addr`.
    Использует `relaxed memory ordering`.
  }
  _Py_atomic_store_ssize_relaxed: procedure(addr: PPy_ssize_t; v: Py_ssize_t); cdecl;

  {
    Атомарно заменяет значение в `addr` на `v` и возвращает старое значение.
    Использует `relaxed memory ordering`.
  }
  _Py_atomic_exchange_uint8_relaxed: function(addr: Puint8_t; v: uint8_t): uint8_t; cdecl;

  {
    Атомарно заменяет значение в `addr` на `v` и возвращает старое значение.
    Использует `relaxed memory ordering`.
  }
  _Py_atomic_exchange_uintptr_relaxed: function(addr: puintptr_t; v: uintptr_t): uintptr_t; cdecl;

  {
    Атомарно сравнивает значение в `addr` с `expected`. Если они равны,
    заменяет его на `desired` и возвращает `True`. В `expected`
    записывается фактическое значение из `addr`.
    Использует `relaxed memory ordering`.
  }
  _Py_atomic_compare_exchange_uint8_relaxed: function(addr: Puint8_t; expected: Puint8_t; desired: uint8_t): cbool; cdecl;

  {
    Атомарно сравнивает значение в `addr` с `expected`. Если они равны,
    заменяет его на `desired` и возвращает `True`.
    Использует `relaxed memory ordering`.
  }
  _Py_atomic_compare_exchange_uintptr_relaxed: function(addr: puintptr_t; expected: puintptr_t; desired: uintptr_t): cbool; cdecl;

implementation

initialization
  Pointer(_Py_atomic_load_uint8_relaxed) := GetProc('_Py_atomic_load_uint8_relaxed');
  Pointer(_Py_atomic_load_uintptr_relaxed) := GetProc('_Py_atomic_load_uintptr_relaxed');
  Pointer(_Py_atomic_load_ssize_relaxed) := GetProc('_Py_atomic_load_ssize_relaxed');

  Pointer(_Py_atomic_store_uint8_relaxed) := GetProc('_Py_atomic_store_uint8_relaxed');
  Pointer(_Py_atomic_store_uintptr_relaxed) := GetProc('_Py_atomic_store_uintptr_relaxed');
  Pointer(_Py_atomic_store_ssize_relaxed) := GetProc('_Py_atomic_store_ssize_relaxed');

  Pointer(_Py_atomic_exchange_uint8_relaxed) := GetProc('_Py_atomic_exchange_uint8_relaxed');
  Pointer(_Py_atomic_exchange_uintptr_relaxed) := GetProc('_Py_atomic_exchange_uintptr_relaxed');

  Pointer(_Py_atomic_compare_exchange_uint8_relaxed) := GetProc('_Py_atomic_compare_exchange_uint8_relaxed');
  Pointer(_Py_atomic_compare_exchange_uintptr_relaxed) := GetProc('_Py_atomic_compare_exchange_uintptr_relaxed');
end.
