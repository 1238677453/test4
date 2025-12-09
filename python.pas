{
  Основной модуль для интеграции с Python C API в Free Pascal.

  Этот модуль предоставляет ключевые определения, типы данных и функции,
  необходимые для взаимодействия с интерпретатором CPython. Он разработан
  с учётом кроссплатформенной совместимости для Windows, Linux и macOS.

  Целевая версия Python: 3.14

  Поддерживаемые режимы компиляции:
  - `PY_3.13`: Обеспечивает частичную совместимость с Python 3.13.
  - `Py_GIL_DISABLED`: Поддержка сборок Python без Global Interpreter Lock (GIL).
  - `PY_LIMITED_API`: Использование ограниченного, но стабильного ABI.
  - `Py_PORTABLE`: Для встраиваемых и портативных версий Python.

  Примечание: Устаревший и нефункциональный API Python 3.14 был исключён.
}
{$mode fpc}
{$I config.inc} // Подключение ключей компиляции

unit python;

interface

uses
  ctypes;

const
  {
    Версия C API, используемая при компиляции модуля.
    Это значение проверяется интерпретатором Python при загрузке,
    чтобы гарантировать бинарную совместимость.
  }
  PYTHON_API_VERSION = 1013;

  {
    Идентификаторы библиотек Python для динамической загрузки.
    Массив содержит имена файлов библиотек для разных операционных систем
    и версий Python, что обеспечивает гибкость при развёртывании.
  }
  {$IFDEF MSWINDOWS}
  PythonFullNameAr: array [0..1] of pansichar = ('python313.dll', 'python314.dll');
  {$ELSE}
  {$IFDEF DARWIN}
  PythonFullNameAr: array [0..1] of pansichar = ('libpython313.dylib', 'libpython314.dylib');
  {$ELSE}
  {$IFDEF LINUX}
  PythonFullNameAr: array [0..1] of pansichar = ('libpython313.so', 'libpython314.so');
  {$ELSE}
  // По умолчанию используется расширение для Linux
  PythonFullNameAr: array [0..1] of pansichar = ('libpython313.so', 'libpython314.so');
  {$ENDIF}
  {$ENDIF}
  {$ENDIF}

// --- Стандартные типы данных C ---
type
  { 8-битное беззнаковое целое (`uint8_t` в C). }
  uint8_t    = byte;
  puint8_t   = ^uint8_t;
  { 16-битное беззнаковое целое (`uint16_t` в C). }
  uint16_t   = word;
  puint16_t  = ^uint16_t;
  { 32-битное беззнаковое целое (`uint32_t` в C). }
  uint32_t   = cardinal;
  puint32_t  = ^uint32_t;
  { 64-битное беззнаковое целое (`uint64_t` в C). }
  uint64_t   = qword;
  puint64_t  = ^uint64_t;
  { Целочисленный тип для хранения указателя (`uintptr_t` в C). }
  uintptr_t  = nativeuint;
  puintptr_t = ^uintptr_t;

// --- Основные типы данных CPython ---
  {
    Тип для хранения размеров, индексов и количества элементов (`ssize_t` в C).
    Значащий тип, размер которого зависит от архитектуры.
  }
  Py_ssize_t  = nativeint;
  PPy_ssize_t = ^Py_ssize_t;

  { Тип для хранения хеш-значений (`Py_hash_t` в C). }
  Py_hash_t = Py_ssize_t;

  { Тип для символов Unicode в кодировке Latin-1 (1 байт). }
  Py_UCS1  = uint8_t;
  PPy_UCS1 = ^Py_UCS1;
  { Тип для символов Unicode в кодировке UCS-2 (2 байта). }
  Py_UCS2  = uint16_t;
  PPy_UCS2 = ^Py_UCS2;
  { Тип для символов Unicode в кодировке UCS-4 (4 байта). }
  Py_UCS4  = uint32_t;
  PPy_UCS4 = ^Py_UCS4;

  {
    Представляет состояние Global Interpreter Lock (GIL) для текущего потока.
    Используется функциями `PyGILState_Ensure` и `PyGILState_Release`.
  }
  PyGILState_STATE = cint;

const
  { Максимальное значение для `Py_ssize_t`, зависящее от платформы. }
  {$IFDEF CPU64}
    {$IFDEF WINDOWS}
      PY_SSIZE_T_MAX = High(Int64); // LLONG_MAX
    {$ELSE}
      PY_SSIZE_T_MAX = High(PtrInt); // ssize_t max on 64-bit Unix
    {$ENDIF}
  {$ELSE}
  PY_SSIZE_T_MAX = High(longint); // INT_MAX
  {$ENDIF}

// --- Флаги методов (ml_flags) ---
  {
    Флаги, определяющие сигнатуру и способ вызова C-функции, реализующей метод.
    Используются в поле `ml_flags` структуры `PyMethodDef`.
  }
  {
    Сигнатура `PyCFunction`.
    Метод принимает `self` (объект, к которому привязан метод) и `args` (кортеж
    позиционных аргументов).
  }
  METH_VARARGS = $0001;

  {
    Сигнатура `PyCFunctionWithKeywords`.
    Метод принимает `self`, `args` и `kwargs` (словарь именованных аргументов).
    `METH_VARARGS` должен быть также установлен.
  }
  METH_KEYWORDS = $0002;

  {
    Сигнатура `PyCFunction`.
    Метод не принимает аргументов (только `self`).
  }
  METH_NOARGS = $0004;

  {
    Сигнатура `PyCFunction`.
    Метод принимает ровно один позиционный аргумент.
  }
  METH_O = $0008;

// --- Флаги типов (tp_flags) ---
  {
    Битовые флаги, определяющие поведение и возможности типа.
    Используются в поле `tp_flags` структуры `PyTypeObject`.
    Для проверки флага используйте `PyType_HasFeature()`.
  }
  {$IFNDEF PY_LIMITED_API}
  { Внутренний флаг: тип инициализирован через `_PyStaticType_InitBuiltin`. }
  _Py_TPFLAGS_STATIC_BUILTIN = 1 shl 1;

  { Значения экземпляра размещены в памяти сразу после объекта. Подразумевает `Py_TPFLAGS_HAVE_GC`. }
  Py_TPFLAGS_INLINE_VALUES = 1 shl 2;

  { VM управляет размещением указателей на weakref. Подразумевает `Py_TPFLAGS_HAVE_GC`. }
  Py_TPFLAGS_MANAGED_WEAKREF = 1 shl 3;

  { VM управляет размещением указателей на `__dict__`. Подразумевает `Py_TPFLAGS_HAVE_GC`. }
  Py_TPFLAGS_MANAGED_DICT = 1 shl 4;

  { Комбинация `Py_TPFLAGS_MANAGED_WEAKREF` и `Py_TPFLAGS_MANAGED_DICT`. }
  Py_TPFLAGS_PREHEADER = Py_TPFLAGS_MANAGED_WEAKREF or Py_TPFLAGS_MANAGED_DICT;

  { Экземпляры типа могут рассматриваться как последовательности при `match`. }
  Py_TPFLAGS_SEQUENCE = 1 shl 5;

  { Экземпляры типа могут рассматриваться как отображения (`mapping`) при `match`. }
  Py_TPFLAGS_MAPPING  = 1 shl 6;
  {$ENDIF}

  { Запрещает создание экземпляров типа (устанавливает `tp_new` в `NULL`). }
  Py_TPFLAGS_DISALLOW_INSTANTIATION = 1 shl 7;

  { Тип является неизменяемым: атрибуты нельзя установить или удалить. }
  Py_TPFLAGS_IMMUTABLETYPE = 1 shl 8;

  { Тип создан динамически в "куче". }
  Py_TPFLAGS_HEAPTYPE = 1 shl 9;

  { Тип может быть использован как базовый для других типов. }
  Py_TPFLAGS_BASETYPE = 1 shl 10;

  { Тип реализует протокол vectorcall (PEP 590) для ускоренного вызова. }
  {$IFNDEF PY_LIMITED_API}
  Py_TPFLAGS_HAVE_VECTORCALL = 1 shl 11;
  _Py_TPFLAGS_HAVE_VECTORCALL = Py_TPFLAGS_HAVE_VECTORCALL; // Псевдоним
  {$ENDIF}

  { Тип полностью инициализирован (`PyType_Ready` был вызван). }
  Py_TPFLAGS_READY    = 1 shl 12;

  { Внутренний флаг: тип находится в процессе инициализации (`PyType_Ready`). }
  Py_TPFLAGS_READYING = 1 shl 13;

  { Объекты этого типа поддерживают сборку мусора. }
  Py_TPFLAGS_HAVE_GC  = 1 shl 14;

  { Зарезервировано для Stackless Python. }
  {$ifdef STACKLESS}
  Py_TPFLAGS_HAVE_STACKLESS_EXTENSION = 3 shl 15;
  {$else}
  Py_TPFLAGS_HAVE_STACKLESS_EXTENSION = 0;
  {$endif}

  { Объекты типа ведут себя как несвязанные методы. }
  Py_TPFLAGS_METHOD_DESCRIPTOR = 1 shl 17;

  { Устаревший флаг, не используется. }
  Py_TPFLAGS_VALID_VERSION_TAG = 1 shl 19;

  { Тип является абстрактным и не может быть инстанциирован. }
  Py_TPFLAGS_IS_ABSTRACT = 1 shl 20;

  { Внутренний флаг для особого поведения встроенных типов при `match`. }
  _Py_TPFLAGS_MATCH_SELF = 1 shl 22;

  { Элементы (`ob_size` * `tp_itemsize`) находятся в конце экземпляра. }
  Py_TPFLAGS_ITEMS_AT_END = 1 shl 23;

  // --- Флаги для быстрой проверки наследования ---
  { Установлен для `long` и его подклассов. }
  Py_TPFLAGS_LONG_SUBCLASS     = 1 shl 24;
  { Установлен для `list` и его подклассов. }
  Py_TPFLAGS_LIST_SUBCLASS     = 1 shl 25;
  { Установлен для `tuple` и его подклассов. }
  Py_TPFLAGS_TUPLE_SUBCLASS    = 1 shl 26;
  { Установлен для `bytes` и его подклассов. }
  Py_TPFLAGS_BYTES_SUBCLASS    = 1 shl 27;
  { Установлен для `unicode` и его подклассов. }
  Py_TPFLAGS_UNICODE_SUBCLASS  = 1 shl 28;
  { Установлен для `dict` и его подклассов. }
  Py_TPFLAGS_DICT_SUBCLASS     = 1 shl 29;
  { Установлен для `BaseException` и его подклассов. }
  Py_TPFLAGS_BASE_EXC_SUBCLASS = 1 shl 30;
  { Установлен для `type` и его подклассов. }
  Py_TPFLAGS_TYPE_SUBCLASS     = 1 shl 31;

  { Флаги по умолчанию для нового типа. }
  Py_TPFLAGS_DEFAULT = Py_TPFLAGS_HAVE_STACKLESS_EXTENSION;

  // --- Флаги для обратной совместимости ---
  { Указывает на наличие поля `tp_finalize`. }
  Py_TPFLAGS_HAVE_FINALIZE    = 1 shl 0;
  { Указывает на наличие поля `tp_version_tag`. }
  Py_TPFLAGS_HAVE_VERSION_TAG = 1 shl 18;

type
  // --- Указатели на основные типы ---
  PPyTypeObject = ^PyTypeObject;
  PPyObject     = ^PyObject;
  PPPyObject    = ^PPyObject;
  PPy_buffer    = ^Py_buffer;

  // --- Типы функций обратного вызова (Callbacks) ---
  { `PyCFunction`: базовый тип для методов с `METH_VARARGS`. }
  PyCFunction = function(self, args: PPyObject): PPyObject; cdecl;

  { `getter`: функция для получения значения атрибута в `PyGetSetDef`. }
  getter = function(obj: PPyObject; closure: Pointer): PPyObject; cdecl;

  { `setter`: функция для установки значения атрибута в `PyGetSetDef`. }
  setter = function(obj: PPyObject; Value: PPyObject; closure: Pointer): cint; cdecl;

  { `destructor`: деструктор объекта. }
  pydestructor = procedure(ob: PPyObject); cdecl;

  { `getattrfunc`: получение атрибута по имени (устаревший стиль). }
  getattrfunc = function(ob1: PPyObject; Name: pansichar): PPyObject; cdecl;

  { `setattrfunc`: установка атрибута по имени (устаревший стиль). }
  setattrfunc = function(ob1: PPyObject; Name: pansichar; ob2: PPyObject): cint; cdecl;

  { `reprfunc`: функция для `repr()` и `str()`. }
  reprfunc = function(ob: PPyObject): PPyObject; cdecl;

  { `hashfunc`: функция для `hash()`. }
  hashfunc = function(ob: PPyObject): Py_hash_t; cdecl;

  { `ternaryfunc`: функция, принимающая три объекта (`pow()`, `__call__`). }
  ternaryfunc = function(ob1, ob2, ob3: PPyObject): PPyObject; cdecl;

  { `getattrofunc`: функция для `getattr()`. }
  getattrofunc = function(ob1, ob2: PPyObject): PPyObject; cdecl;

  { `setattrofunc`: функция для `setattr()`. }
  setattrofunc = function(ob1, ob2, ob3: PPyObject): cint; cdecl;

  { `objobjargproc`: процедура, принимающая три объекта (`mp_ass_subscript`). }
  objobjargproc = function(obj1, obj2, obj3: PPyObject): cint; cdecl;

  { `traverseproc`: обход объекта сборщиком мусора. }
  traverseproc = function(ob1: PPyObject; proc: Pointer; ptr: Pointer): cint; cdecl;

  { `inquiry`: функция, возвращающая `cint` (0/1 или длину). }
  inquiry = function(ob1: PPyObject): cint; cdecl;

  { `richcmpfunc`: функция для "богатых" сравнений (`==`, `!=`, `<`, `>`). }
  richcmpfunc = function(ob1, ob2: PPyObject; i: cint): PPyObject; cdecl;

  { `getiterfunc`: функция для `iter()`. }
  getiterfunc = function(ob1: PPyObject): PPyObject; cdecl;

  { `iternextfunc`: функция для `next()`. }
  iternextfunc = function(ob1: PPyObject): PPyObject; cdecl;

  { `descrgetfunc`: геттер для дескрипторов (`__get__`). }
  descrgetfunc = function(ob1, ob2, ob3: PPyObject): PPyObject; cdecl;

  { `descrsetfunc`: сеттер для дескрипторов (`__set__`). }
  descrsetfunc = function(ob1, ob2, ob3: PPyObject): cint; cdecl;

  { `initproc`: инициализатор (`__init__`). }
  initproc = function(self, args, kwds: PPyObject): cint; cdecl;

  { `newfunc`: конструктор (`__new__`). }
  newfunc = function(subtype: PPyTypeObject; args, kwds: PPyObject): PPyObject; cdecl;

  { `allocfunc`: функция выделения памяти. }
  allocfunc = function(self: PPyTypeObject; nitems: Py_ssize_t): PPyObject; cdecl;

  { `vectorcallfunc`: функция для протокола `vectorcall`. }
  vectorcallfunc = function(callable: PPyObject; const args: PPPyObject;
    nargsf: csize_t; kwnames: PPyObject): PPyObject; cdecl;

  { `getbufferproc`: функция для получения буфера. }
  getbufferproc = function(self: PPyObject; buffer: PPy_buffer; i: cint): cint; cdecl;

  { `releasebufferproc`: функция для освобождения буфера. }
  releasebufferproc = procedure(self: PPyObject; buffer: PPy_buffer); cdecl;

  PPyMethodDef = ^PyMethodDef;
  {
    Структура, описывающая один метод в модуле или типе.
    Массив таких структур используется в `PyModuleDef` и `PyTypeObject`.
  }
  PyMethodDef  = record
    ml_name:  pansichar;    { Имя метода. }
    ml_meth:  PyCFunction;  { Указатель на C-функцию. }
    ml_flags: cint;         { Флаги вызова (`METH_*`). }
    ml_doc:   pansichar;    { Строка документации. }
  end;

  PPyMemberDef = ^PyMemberDef;
  {
    Структура, описывающая член (атрибут) типа данных C.
    Используется для прямого доступа к полям структуры из Python.
  }
  PyMemberDef  = record
    Name:   pansichar;      { Имя члена. }
    _type:  cint;           { Тип данных (`T_INT`, `T_STRING`). }
    offset: Py_ssize_t;     { Смещение поля в байтах. }
    flags:  cint;           { Флаги доступа (`READONLY`). }
    doc:    pansichar;      { Строка документации. }
  end;

  PPyGetSetDef = ^PyGetSetDef;
  {
    Структура, описывающая вычисляемый атрибут типа.
    Доступ к атрибуту осуществляется через `getter` и `setter`.
  }
  PyGetSetDef  = record
    Name:    pansichar;     { Имя атрибута. }
    get:     getter;        { Функция-геттер. }
    _set:    setter;        { Функция-сеттер. }
    doc:     pansichar;     { Строка документации. }
    closure: Pointer;       { Данные для передачи в getter/setter. }
  end;

  {
    Структура, предоставляющая C-уровневый доступ к памяти
    объекта через буферный протокол.
  }
  Py_buffer = record
    buf:      Pointer;      { Указатель на начало памяти. }
    obj:      PPyObject;    { Объект-владелец буфера. }
    len:      Py_ssize_t;   { Общий размер буфера в байтах. }
    itemsize: Py_ssize_t;   { Размер одного элемента в байтах. }
    ReadOnly: cint;         { 1, если буфер только для чтения. }
    ndim:     cint;         { Количество измерений массива. }
    format:   pansichar;    { Формат элемента в стиле `struct`. }
    shape:    PPy_ssize_t;  { Форма N-мерного массива. }
    strides:  PPy_ssize_t;  { Шаги (в байтах) для каждого измерения. }
    suboffsets: PPy_ssize_t; { Для непрямых (indirect) массивов. }
    internal: Pointer;      { Зарезервировано для внутреннего использования. }
  end;

  PPyBufferProcs = ^PyBufferProcs;
  {
    Структура с указателями на функции буферного протокола.
    Используется в `tp_as_buffer` структуры `PyTypeObject`.
  }
  PyBufferProcs  = record
    bf_getbuffer:     getbufferproc;
    bf_releasebuffer: releasebufferproc;
  end;

// --- Основные структуры объектов ---
  PPyMutex = ^PyMutex;
  {
    Лёгкий мьютекс CPython для синхронизации в сборках без GIL.
  }
  PyMutex  = packed record
    _locked:  byte; // 0 - разблокирован, 1 - заблокирован.
    {$IFDEF MSWINDOWS}
    // Выравнивание для совместимости с MSVC
    _aligner: packed array [0..SizeOf(Pointer) - 2] of byte;
  {$ENDIF}
  end;

  {
    Базовая структура для всех объектов Python.
  }
  {$IFDEF Py_GIL_DISABLED}
  // --- Структура PyObject для сборок без GIL ---
  PyObject = packed record
    ob_tid: uintptr_t;         { ID потока-владельца. }
    ob_flags: uint16_t;        { Флаги объекта. }
    ob_mutex: PyMutex;         { Мьютекс объекта. }
    ob_gc_bits: uint8_t;       { Биты состояния для GC. }
    ob_ref_local: uint32_t;    { Локальный счетчик ссылок. }
    ob_ref_shared: Py_ssize_t; { Общий (атомарный) счетчик ссылок. }
    ob_type: PPyTypeObject;    { Указатель на тип объекта. }
  end;
  {$ELSE}
  // --- Структура PyObject для сборок с GIL ---
  {$IF SizeOf(Pointer) <= 4}
  // --- 32-битная архитектура ---
  PyObject = packed record
    ob_refcnt: Py_ssize_t;
    ob_type:   PPyTypeObject;
  end;
  {$ELSE}
  // --- 64-битная архитектура ---
  PyObject = record
    case integer of
      0: (
        ob_refcnt_full: int64;
        ob_type_full: PPyTypeObject
      );
      1: (
        {$IFDEF ENDIAN_BIG}
        ob_flags: uint16_t;
        ob_overflow: uint16_t;
        ob_refcnt: uint32_t;
        {$ELSE}
        ob_refcnt: uint32_t;
        ob_overflow: uint16_t;
        ob_flags: uint16_t;
        {$ENDIF}
        ob_type: PPyTypeObject
      );
  end;
  {$ENDIF}
  {$ENDIF}

  PPyVarObject = ^PyVarObject;
  {
    Расширение `PyObject` для объектов переменного размера (`list`, `tuple`).
  }
  PyVarObject  = record
    ob_base: PyObject;
    ob_size: Py_ssize_t; { Количество элементов. }
  end;

  PPyNumberMethods = ^PyNumberMethods;
  {
    Структура с указателями на функции, реализующие числовые протоколы.
    Используется в `tp_as_number` структуры `PyTypeObject`.
  }
  PyNumberMethods  = record
    nb_add:   ternaryfunc;       { + }
    nb_subtract: ternaryfunc;    { - }
    nb_multiply: ternaryfunc;    { * }
    nb_remainder: ternaryfunc;   { % }
    nb_divmod: ternaryfunc;      { divmod() }
    nb_power: ternaryfunc;       { pow() }
    nb_negative: reprfunc;       { - (унарный) }
    nb_positive: reprfunc;       { + (унарный) }
    nb_absolute: reprfunc;       { abs() }
    nb_bool:  inquiry;           { bool() }
    nb_invert: reprfunc;         { ~ }
    nb_lshift: ternaryfunc;      { << }
    nb_rshift: ternaryfunc;      { >> }
    nb_and:   ternaryfunc;       { & }
    nb_xor:   ternaryfunc;       { ^ }
    nb_or:    ternaryfunc;       { | }
    nb_int:   reprfunc;          { int() }
    nb_reserved: Pointer;        { Ранее `nb_long`. }
    nb_float: reprfunc;          { float() }
    nb_inplace_add: ternaryfunc; { += }
    nb_inplace_subtract: ternaryfunc; { -= }
    nb_inplace_multiply: ternaryfunc; { *= }
    nb_inplace_remainder: ternaryfunc; { %= }
    nb_inplace_power: ternaryfunc;    { **= }
    nb_inplace_lshift: ternaryfunc;   { <<= }
    nb_inplace_rshift: ternaryfunc;   { >>= }
    nb_inplace_and: ternaryfunc;      { &= }
    nb_inplace_xor: ternaryfunc;      { ^= }
    nb_inplace_or: ternaryfunc;       { |= }
    nb_floor_divide: ternaryfunc;     { // }
    nb_true_divide: ternaryfunc;      { / }
    nb_inplace_floor_divide: ternaryfunc; { //= }
    nb_inplace_true_divide: ternaryfunc;  { /= }
    nb_index: reprfunc;               { operator.index() }
    nb_matrix_multiply: ternaryfunc;  { @ }
    nb_inplace_matrix_multiply: ternaryfunc; { @= }
  end;

  PPySequenceMethods = ^PySequenceMethods;
  {
    Структура с указателями на функции, реализующие протоколы последовательностей.
    Используется в `tp_as_sequence` структуры `PyTypeObject`.
  }
  PySequenceMethods  = record
    sq_length:   inquiry;       { len() }
    sq_concat:   ternaryfunc;   { + }
    sq_repeat:   descrgetfunc;  { * }
    sq_item:     descrgetfunc;  { __getitem__ }
    sq_ass_item: descrsetfunc;  { __setitem__ }
    sq_contains: inquiry;       { in }
    sq_inplace_concat: ternaryfunc; { += }
    sq_inplace_repeat: descrgetfunc;  { *= }
  end;

  PPyMappingMethods = ^PyMappingMethods;
  {
    Структура с указателями на функции, реализующие протоколы отображений.
    Используется в `tp_as_mapping` структуры `PyTypeObject`.
  }
  PyMappingMethods  = record
    mp_length:    inquiry;       { len() }
    mp_subscript: ternaryfunc;   { __getitem__ }
    mp_ass_subscript: objobjargproc; { __setitem__ }
  end;

  {
    Структура, определяющая новый тип Python. Содержит всю информацию
    о поведении типа: имя, размеры, методы, протоколы и т.д.
  }
  PyTypeObject = record
    ob_base:      PyVarObject;
    tp_name:      pansichar;      { Имя типа в формате "<module>.<name>". }
    tp_basicsize: Py_ssize_t;      { Размер экземпляра в байтах. }
    tp_itemsize:  Py_ssize_t;      { Размер элемента для объектов переменного размера. }
    tp_dealloc:  pydestructor;      { Деструктор. }
    tp_vectorcall_offset: Py_ssize_t; { Смещение к функции `vectorcall`. }
    tp_as_async: Pointer;         { `PyAsyncMethods` для `await`, `aiter`, `anext`. }
    tp_repr:     reprfunc;        { Функция для `repr()`. }
    tp_as_number:   PPyNumberMethods; { Числовые методы. }
    tp_as_sequence: PPySequenceMethods; { Методы последовательности. }
    tp_as_mapping:  PPyMappingMethods;  { Методы отображения. }
    tp_hash:     hashfunc;        { Функция для `hash()`. }
    tp_call:     ternaryfunc;     { Функция для вызова объекта `obj(...)`. }
    tp_str:      reprfunc;        { Функция для `str()`. }
    tp_getattro: getattrofunc;    { Функция для `getattr`. }
    tp_setattro: setattrofunc;    { Функция для `setattr`. }
    tp_as_buffer: PPyBufferProcs; { Методы буферного протокола. }
    tp_flags: culong;             { Битовые флаги (`Py_TPFLAGS_*`). }
    tp_doc:   pansichar;          { Строка документации (`__doc__`). }
    tp_traverse: traverseproc;    { Обход объекта сборщиком мусора. }
    tp_clear:    inquiry;         { Очистка внутренних ссылок. }
    tp_richcompare: richcmpfunc;  { "Богатые" сравнения (`==`, `!=`, `<`, `>`). }
    tp_weaklistoffset: Py_ssize_t; { Смещение к списку слабых ссылок. }
    tp_iter:     getiterfunc;     { Получение итератора (`iter()`). }
    tp_iternext: iternextfunc;    { Получение следующего элемента итератора (`next()`). }
    tp_methods:   PPyMethodDef;   { Массив методов типа. }
    tp_members:   PPyMemberDef;   { Массив членов типа. }
    tp_getset:    PPyGetSetDef;   { Массив вычисляемых атрибутов. }
    tp_base:      PPyTypeObject;  { Базовый тип. }
    tp_dict:      PPyObject;      { Словарь атрибутов типа (`__dict__`). }
    tp_descr_get: descrgetfunc;   { Геттер для дескрипторов (`__get__`). }
    tp_descr_set: descrsetfunc;   { Сеттер для дескрипторов (`__set__`). }
    tp_dictoffset: Py_ssize_t;    { Смещение к словарю экземпляра (`__dict__`). }
    tp_init:  initproc;           { Инициализатор (`__init__`). }
    tp_alloc: allocfunc;          { Функция выделения памяти. }
    tp_new:   newfunc;            { Функция создания экземпляра (`__new__`). }
    tp_free:  pydestructor;       { Низкоуровневое освобождение памяти. }
    tp_is_gc: inquiry;            { Проверка, отслеживается ли объект GC. }
    tp_bases:    PPyObject;       { Кортеж базовых типов (`__bases__`). }
    tp_mro:      PPyObject;       { Порядок разрешения методов (`__mro__`). }
    tp_cache:    Pointer;         { Внутренний кэш. }
    tp_subclasses: Pointer;       { Список подклассов. }
    tp_weaklist: PPyObject;       { Список слабых ссылок на тип. }
    tp_version_tag: cuint;        { Тег версии кэша атрибутов типа. }
    tp_finalize:    pydestructor; { Финализатор. }
    tp_vectorcall:  vectorcallfunc; { Указатель на функцию `vectorcall`. }
    tp_watched: cuchar;
    tp_versions_used: cushort;
    tp_valordictoffset:      Py_ssize_t;
    tp_valormetaclassoffset: Py_ssize_t;
    tp_valorwarnoffset:      Py_ssize_t;
    tp_managed_dict:     PPPyObject;
    tp_managed_dict_set: function(dict_ptr: PPPyObject; Value: PPyObject): cint; cdecl;
    tp_slots: Pointer;
    tp_base_token: Pointer;
  end;

  PPy_Identifier = ^Py_Identifier;
  {
    Структура для управления статическими строками-идентификаторами
    с ленивым интернированием для оптимизации.
  }
  Py_Identifier  = record
    str:   PChar;       { Строковое представление. }
    index: Py_ssize_t;  { Индекс в кэше (-1, если не инициализирован). }
    mutex: record       { Мьютекс для потокобезопасной инициализации. }
      v: uint8_t;
      end;
  end;

const
  { Флаг бессмертного объекта (игнорируется GC). }
  _Py_IMMORTAL_FLAGS = 1 shl 0;
  { Флаг статически размещенного объекта. }
  _Py_STATICALLY_ALLOCATED_FLAG = 1 shl 2;

  {$IFDEF Py_GIL_DISABLED}
  { Начальное значение локального счетчика ссылок для "бессмертных" объектов. }
  _Py_IMMORTAL_REFCNT_LOCAL = High(uint32);
  {$ENDIF}

  {
    Начальное значение счетчика ссылок для статических "бессмертных"
    объектов (встроенных типов, синглтонов).
  }
  {$IF SizeOf(Pointer) > 4} // 64-bit
  _Py_IMMORTAL_INITIAL_REFCNT = 3 shl 30;
  _Py_STATIC_FLAG_BITS = _Py_IMMORTAL_FLAGS or _Py_STATICALLY_ALLOCATED_FLAG;
  _Py_STATIC_IMMORTAL_INITIAL_REFCNT =
    CUInt64(_Py_IMMORTAL_INITIAL_REFCNT) or (CUInt64(_Py_STATIC_FLAG_BITS) shl 48);
  {$ELSE} // 32-bit
  _Py_STATIC_IMMORTAL_INITIAL_REFCNT = 7 shl 28;
  {$ENDIF}

  // --- Идентификаторы встроенных констант ---
  {
    Используются с `Py_GetConstant` и `Py_GetConstantBorrowed`.
  }
  Py_CONSTANT_NONE     = 0;  // `None`
  Py_CONSTANT_FALSE    = 1;  // `False`
  Py_CONSTANT_TRUE     = 2;  // `True`
  Py_CONSTANT_ELLIPSIS = 3;  // `...`
  Py_CONSTANT_NOT_IMPLEMENTED = 4; // `NotImplemented`
  Py_CONSTANT_ZERO     = 5;  // `0` (int)
  Py_CONSTANT_ONE      = 6;  // `1` (int)
  Py_CONSTANT_EMPTY_STR = 7; // `''` (пустая строка)
  Py_CONSTANT_EMPTY_BYTES = 8; // `b''` (пустые байты)
  Py_CONSTANT_EMPTY_TUPLE = 9; // `()` (пустой кортеж)

var
  Py_GetVersion: function: pansichar; cdecl;
  PyType_GetFlags: function(tp: PPyTypeObject): culong; cdecl;
  PyType_IsSubtype: function(a, b: PPyTypeObject): cbool; cdecl;
  PyMutex_Lock: procedure(m: PPyMutex); cdecl;
  PyMutex_Unlock: procedure(m: PPyMutex); cdecl;
  {$IFNDEF PY_3.13}
  PyMutex_IsLocked: function(m: PPyMutex): cbool; cdecl;
  {$ENDIF}
  PyGILState_Check: function: cint; cdecl;
  PyGILState_Ensure: function(): PyGILState_STATE; cdecl;
  PyGILState_Release: procedure(state: PyGILState_STATE); cdecl;
  Py_IncRef: procedure(obj: PPyObject); cdecl;
  Py_DecRef: procedure(obj: PPyObject); cdecl;
  PyObject_Init: function(op: PPyObject; typeobj: PPyTypeObject): PPyObject; cdecl;
  PyObject_HasAttr: function(o: PPyObject; attr_name: PPyObject): cint; cdecl;
  PyObject_HasAttrString: function(o: PPyObject; const attr_name: pansichar): cint; cdecl;
  PyObject_DelAttr: function(o: PPyObject; attr_name: PPyObject): cint; cdecl;
  PyObject_DelAttrString: function(o: PPyObject; const attr_name: pansichar): cint; cdecl;
  PyObject_GetAttrString: function(o: PPyObject; const attr_name: pansichar): PPyObject; cdecl;
  PyObject_SetAttrString: function(ob: PPyObject; key: pansichar;
  Value: PPyObject): integer; cdecl;
  Py_IsNone: function(x: PPyObject): cbool; cdecl;
  PyErr_Clear: procedure; cdecl;

  {$IFDEF Py_LIMITED_API}
  Py_GetConstantBorrowed: function(constant_id: cuint): PPyObject; cdecl;
  Py_GetConstant: function(constant_id: cuint): PPyObject; cdecl;
  {$ENDIF}

  Py_None: PPyObject;

// --- Макросы API (реализованы как inline-функции) ---
{ Безопасно приводит указатель к `PPyObject` (аналог `_PyObject_CAST`). }
function _PyObject_CAST(ob: Pointer): PPyObject; inline;
{ Возвращает указатель на тип объекта (аналог `Py_TYPE`). }
function Py_TYPE(o: PPyObject): PPyTypeObject; inline;
{ Проверяет, установлен ли у типа флаг `feature` (аналог `PyType_HasFeature`). }
function PyType_HasFeature(o: PPyTypeObject; feature: culong): cbool; inline;
{ Быстрая проверка, является ли тип подклассом с флагом `feature` (аналог `PyType_FastSubclass`). }
function PyType_FastSubclass(o: PPyTypeObject; feature: culong): cbool; inline;
{ Проверяет, является ли тип объекта `ob` в точности `type` (аналог `Py_IS_TYPE`). }
function Py_IS_TYPE(ob: PPyObject; tp: PPyTypeObject): cbool; inline;
{ Проверяет, что тип `obj` совпадает с `t` или является его подтипом (аналог `PyObject_TypeCheck`). }
function PyObject_TypeCheck(obj: PPyObject; t: PPyTypeObject): cbool; inline;
{ Уменьшает счётчик ссылок объекта, если указатель не `nil` (аналог `Py_XDECREF`). }
procedure Py_XDECREF(op: PPyObject); inline;
{ Инициализирует заголовок `PyObject` для статических объектов (аналог `PyObject_HEAD_INIT`). }
procedure PyObject_HEAD_INIT(obj: Pointer; ObType: PPyTypeObject); inline;

// --- Вспомогательные функции Pascal ---
{ Загружает динамическую библиотеку Python и инициализирует указатели на функции. }
procedure InitPythonAPI;
{ Возвращает адрес функции из загруженной библиотеки Python по её имени. }
function GetProc(const Name: pansichar): Pointer;

// --- Отладочные функции ---
procedure writeOk;
procedure writeError;
procedure writeDot;
procedure writeDel;
procedure writeBox;

implementation

uses
  DynLibs
  {$IFDEF Py_GIL_DISABLED}
 ,py_atomic_ext
  {$ENDIF}
  ;

const
  PythonLib: TLibHandle = Default(TLibHandle);
  _Py_NoneStruct: PPyObject = Default(PPyObject);

procedure PyObject_HEAD_INIT(obj: Pointer; ObType: PPyTypeObject); inline;
var
  pyObj: PPyObject;
begin
  pyObj := PPyObject(obj);
  {$IFDEF Py_GIL_DISABLED}
  pyObj^.ob_tid := 0;
  pyObj^.ob_flags := _Py_STATICALLY_ALLOCATED_FLAG;
  pyObj^.ob_mutex := Default(PyMutex);
  pyObj^.ob_gc_bits := 0;
  pyObj^.ob_ref_local := _Py_IMMORTAL_REFCNT_LOCAL;
  pyObj^.ob_ref_shared := 0;
  pyObj^.ob_type := ObType;
  {$ELSE}
  {$IF SizeOf(Pointer) <= 4}
  pyObj^.ob_refcnt := _Py_STATIC_IMMORTAL_INITIAL_REFCNT;
  {$ELSE}
  pyObj^.ob_refcnt_full := _Py_STATIC_IMMORTAL_INITIAL_REFCNT;
  {$ENDIF}
  pyObj^.ob_type := ObType;
  {$ENDIF}
end;

function _PyObject_CAST(ob: Pointer): PPyObject;
begin
  Result := PPyObject(ob);
end;

function Py_TYPE(o: PPyObject): PPyTypeObject;
begin
  if Assigned(o) then
    Result := o^.ob_type
  else
    Result := nil;
end;

function PyType_HasFeature(o: PPyTypeObject; feature: culong): cbool;
begin
  {$IFDEF Py_LIMITED_API}
  Result := (PyType_GetFlags(o) and feature) <> 0;
  {$ELSE}
  Result := (o^.tp_flags and feature) <> 0;
  {$ENDIF}
end;

function PyType_FastSubclass(o: PPyTypeObject; feature: culong): cbool;
begin
  Result := PyType_HasFeature(o, feature);
end;

function Py_IS_TYPE(ob: PPyObject; tp: PPyTypeObject): cbool;
begin
  Result := Py_TYPE(ob) = tp;
end;

function PyObject_TypeCheck(obj: PPyObject; t: PPyTypeObject): cbool;
begin
  Result := Py_IS_TYPE(obj, t) or PyType_IsSubtype(Py_TYPE(obj), t);
end;

procedure Py_XDECREF(op: PPyObject);
begin
  if Assigned(op) then
    Py_DecRef(op);
end;

{
  Формирует путь к библиотеке Python для встраиваемой (portable) версии.
}
function PythonDLLEmbedded(const PythonFullPath: ansistring; index: integer): ansistring;
var
  i, last: integer;
begin
  Result := '';
  last   := 0;
  for i := Length(PythonFullPath) downto 1 do
    {$IFDEF MSWINDOWS}
    if PythonFullPath[i] = '\' then
    {$ELSE}
    if PythonFullPath[i] = '/' then
    {$ENDIF}
    begin
      last := i;
      Break;
    end;
  Result := Copy(PythonFullPath, 1, last) + PythonFullNameAr[index];
end;

procedure InitPythonAPI;
var
  i: integer;
begin
  {$IFDEF Py_PORTABLE}
  for i := low(PythonFullNameAr) to high(PythonFullNameAr) do
  begin
    PythonLib := LoadLibrary(PythonDLLEmbedded(ParamStr(0), i));
    if PythonLib <> NilHandle then exit;
  end;
  {$IFDEF DEBUG}
  writeError;
  Writeln(PythonFullNameAr[i]);
  {$ENDIF}
  {$ENDIF}
  for i := low(PythonFullNameAr) to High(PythonFullNameAr) do
  begin
    PythonLib := LoadLibrary(PythonFullNameAr[i]);
    if PythonLib <> NilHandle then exit;
    {$IFDEF DEBUG}
    writeError;
    Writeln(PythonFullNameAr[i]);
    {$ENDIF}
  end;
end;

function GetProc(const Name: pansichar): Pointer;
begin
  Result := GetProcedureAddress(PythonLib, Name);
  {$IFDEF DEBUG}
  if Assigned(Result) then
    writeOk
  else
    writeError;
  writeln(Name);
  exit;
  {$ENDIF}
  {$IFDEF PY_CONSOLE}
  if not assigned(Result) then
    writeln('✗ ', Name);
  {$ENDIF}
end;

procedure writeOk;
begin
  Write('✓ ');
end;

procedure writeError;
begin
  Write('✗ ');
end;

procedure writeDot;
begin
  Write('.');
end;

procedure writeDel;
begin
  Write(#$E2#$8C#$AB, ' ');
end;

procedure writeBox;
begin
  Write('📦 ');
end;

var
  p: Pointer;

initialization
  InitPythonAPI;
  p := GetProc('PySys_WriteStdout');
  Pointer(Py_GetVersion) := GetProc('Py_GetVersion');

  {$IFDEF DEBUG}
  writeln('Compiler Version: ', {$I %FPCVERSION%});
  writeln('Compilation Date: ', {$I %DATE%});
  if Assigned(Py_GetVersion) then
    writeln('Python Version: ', Py_GetVersion)
  else
    writeln('Python Version: Not available');
  {$ENDIF}

  Pointer(PyType_GetFlags)  := GetProc('PyType_GetFlags');
  Pointer(PyType_IsSubtype) := GetProc('PyType_IsSubtype');
  Pointer(PyMutex_Lock)      := GetProc('PyMutex_Lock');
  Pointer(PyMutex_Unlock)    := GetProc('PyMutex_Unlock');
  {$IFNDEF PY_3.13}
  Pointer(PyMutex_IsLocked) := GetProc('PyMutex_IsLocked');
  {$ENDIF}
  Pointer(PyGILState_Check)  := GetProc('PyGILState_Check');
  Pointer(PyGILState_Ensure) := GetProc('PyGILState_Ensure');
  Pointer(PyGILState_Release) := GetProc('PyGILState_Release');
  Pointer(Py_IncRef) := GetProc('Py_IncRef');
  Pointer(Py_DecRef) := GetProc('Py_DecRef');
  Pointer(PyObject_Init)    := GetProc('PyObject_Init');
  Pointer(PyObject_HasAttr) := GetProc('PyObject_HasAttr');
  Pointer(PyObject_HasAttrString) := GetProc('PyObject_HasAttrString');
  Pointer(PyObject_DelAttr) := GetProc('PyObject_DelAttr');
  Pointer(PyObject_DelAttrString) := GetProc('PyObject_DelAttrString');
  Pointer(PyObject_GetAttrString) := GetProc('PyObject_GetAttrString');
  Pointer(PyObject_SetAttrString) := GetProc('PyObject_SetAttrString');
  Pointer(Py_IsNone)   := GetProc('Py_IsNone');
  Pointer(PyErr_Clear) := GetProc('PyErr_Clear');

  {$IFDEF Py_LIMITED_API}
  Pointer(Py_GetConstantBorrowed) := GetProc('Py_GetConstantBorrowed');
  Pointer(Py_GetConstant) := GetProc('Py_GetConstant');
  if Assigned(Py_GetConstantBorrowed) then
    Py_None := Py_GetConstantBorrowed(Py_CONSTANT_NONE)
  else
    Py_None := nil;
  {$ELSE}
  Py_None := GetProc('_Py_NoneStruct');
  {$ENDIF}

finalization
  if PythonLib <> NilHandle then
  begin
    FreeLibrary(PythonLib);
    PythonLib := 0;
  end;
end.
