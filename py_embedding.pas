{
  Модуль для встраивания интерпретатора Python в приложения.

  Этот модуль предоставляет функции для инициализации, настройки,
  выполнения кода и завершения работы интерпретатора Python,
  когда он используется как компонент в другом приложении.

  Целевая версия Python: 3.14
}
{$mode objfpc}
{$I config.inc}

unit py_embedding;

interface

uses
  ctypes, python;

var
  {
    Инициализирует интерпретатор Python.
    Должна быть вызвана перед использованием любых других функций Python C API.
  }
  Py_Initialize: procedure; cdecl;

  {
    Инициализирует интерпретатор с расширенной конфигурацией.
    `initsigs`: если 0, обработчики сигналов Python не устанавливаются.
  }
  Py_InitializeEx: procedure(initsigs: cint); cdecl;

  {
    Завершает работу интерпретатора и освобождает все ресурсы.
    Возвращает 0 при успехе.
  }
  Py_FinalizeEx: function: cint; cdecl;

  {
    Проверяет, был ли инициализирован интерпретатор Python.
    Возвращает ненулевое значение, если интерпретатор активен.
  }
  Py_IsInitialized: function: cint; cdecl;

  {
    Выполняет строку Python-кода в контексте модуля `__main__`.
    Возвращает 0 при успехе, -1 при ошибке.
  }
  PyRun_SimpleString: function(command: pansichar): cint; cdecl;

  {
    Выполняет строку кода с указанием глобального и локального словарей.
    `start`: начальный токен для парсинга (e.g., `Py_file_input`).
    Возвращает результат выполнения или `nil` при ошибке.
  }
  PyRun_String: function(str: pansichar; start: cint; globals, locals: PPyObject): PPyObject; cdecl;

  {
    Устанавливает имя программы (`sys.executable`).
    Должна быть вызвана до `Py_Initialize`.
  }
  Py_SetProgramName: procedure(name: PWideChar); cdecl;

  {
    Возвращает имя программы, установленное `Py_SetProgramName`.
  }
  Py_GetProgramName: function: PWideChar; cdecl;

  {
    Устанавливает "домашний" каталог Python (путь к стандартной библиотеке).
    Должна быть вызвана до `Py_Initialize`.
  }
  Py_SetPythonHome: procedure(home: PWideChar); cdecl;

  {
    Возвращает "домашний" каталог Python.
  }
  Py_GetPythonHome: function: PWideChar; cdecl;

implementation

initialization
  Pointer(Py_Initialize) := GetProc('Py_Initialize');
  Pointer(Py_InitializeEx) := GetProc('Py_InitializeEx');
  Pointer(Py_FinalizeEx) := GetProc('Py_FinalizeEx');
  Pointer(Py_IsInitialized) := GetProc('Py_IsInitialized');

  Pointer(PyRun_SimpleString) := GetProc('PyRun_SimpleString');
  Pointer(PyRun_String) := GetProc('PyRun_String');

  Pointer(Py_SetProgramName) := GetProc('Py_SetProgramName');
  Pointer(Py_GetProgramName) := GetProc('Py_GetProgramName');
  Pointer(Py_SetPythonHome) := GetProc('Py_SetPythonHome');
  Pointer(Py_GetPythonHome) := GetProc('Py_GetPythonHome');
end.
