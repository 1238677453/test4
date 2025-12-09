{
  Модуль для взаимодействия с `sys` объектами Python.

  Предоставляет функции для доступа к переменным и функциям модуля `sys`,
  таким как потоки вывода, опции командной строки и другие
  системные параметры.

  Целевая версия Python: 3.14
}
{$mode objfpc}
{$I config.inc}

unit py_sysmodule;

interface

uses
  ctypes, python;

var
  {
    Получает атрибут из модуля `sys` по имени объекта.
    Возвращает `nil` при ошибке.
  }
  PySys_GetAttr: function(name: PPyObject): PPyObject; cdecl;

  {
    Получает атрибут из модуля `sys` по имени C-строки.
    Возвращает `nil` при ошибке.
  }
  PySys_GetAttrString: function(name: pansichar): PPyObject; cdecl;

  {
    Получает атрибут из `sys` (опционально).
    Возвращает 0 при успехе, -1 при ошибке.
  }
  PySys_GetOptionalAttr: function(name: PPyObject; result: PPPyObject): cint; cdecl;

  {
    Получает атрибут из `sys` по C-строке (опционально).
    Возвращает 0 при успехе, -1 при ошибке.
  }
  PySys_GetOptionalAttrString: function(name: pansichar; result: PPPyObject): cint; cdecl;

  {
    Возвращает объект из `sys` по имени C-строки (устаревший аналог `GetAttrString`).
  }
  PySys_GetObject: function(name: pansichar): PPyObject; cdecl;

  {
    Устанавливает объект в `sys` по имени C-строки.
  }
  PySys_SetObject: function(name: pansichar; v: PPyObject): cint; cdecl;

  {
    Выводит форматированную строку в `sys.stdout`.
  }
  PySys_WriteStdout: procedure(const format: pansichar); cdecl; varargs;

  {
    Выводит форматированную строку в `sys.stderr`.
  }
  PySys_WriteStderr: procedure(const format: pansichar); cdecl; varargs;

  {
    Форматирует и выводит строку в `sys.stdout`.
  }
  PySys_FormatStdout: procedure(const format: pansichar); cdecl; varargs;

  {
    Форматирует и выводит строку в `sys.stderr`.
  }
  PySys_FormatStderr: procedure(const format: pansichar); cdecl; varargs;

  {
    Возвращает словарь `sys.xoptions`.
  }
  PySys_GetXOptions: function: PPyObject; cdecl;

implementation

initialization
  Pointer(PySys_GetAttr) := GetProc('PySys_GetAttr');
  Pointer(PySys_GetAttrString) := GetProc('PySys_GetAttrString');
  Pointer(PySys_GetOptionalAttr) := GetProc('PySys_GetOptionalAttr');
  Pointer(PySys_GetOptionalAttrString) := GetProc('PySys_GetOptionalAttrString');
  Pointer(PySys_GetObject) := GetProc('PySys_GetObject');
  Pointer(PySys_SetObject) := GetProc('PySys_SetObject');
  Pointer(PySys_WriteStdout) := GetProc('PySys_WriteStdout');
  Pointer(PySys_WriteStderr) := GetProc('PySys_WriteStderr');
  Pointer(PySys_FormatStdout) := GetProc('PySys_FormatStdout');
  Pointer(PySys_FormatStderr) := GetProc('PySys_FormatStderr');
  Pointer(PySys_GetXOptions) := GetProc('PySys_GetXOptions');
end.
