# Sony PRS-T1 USB Fix

Исправление проблемы с USB на электронной книге Sony PRS-T1.

## Проблема

После некоторых прошивок или модификаций PRS-T1 перестаёт работать USB:
- Устройство не определяется компьютером
- Зависание при подключении USB-кабеля
- Не работает зарядка через USB

## Причина

Несовпадение версий символов (modversions CRC) между ядром и модулем `g_android.ko` в ramdisk.

При загрузке система ищет модули сначала в `/lib/modules/` (ramdisk), где лежит сломанный модуль, игнорируя рабочий в `/system/lib/modules/`.

## Решение

### Быстрый фикс

1. Скопируй файлы на SD-карту:
```
SD_CARD/tools/
├── g_android.ko
└── arcotg_udc.ko
```

2. На устройстве (Terminal Emulator):
```sh
mount -o remount,rw /system
busybox cp /mnt/extsd/tools/g_android.ko /system/lib/modules/
busybox cp /mnt/extsd/tools/arcotg_udc.ko /system/lib/modules/
```

3. **Постоянный фикс** — добавь в начало `/system/etc/firewall.sh`:
```sh
# === USB MODULE FIX ===
busybox cp /system/lib/modules/g_android.ko /lib/modules/2.6.35.3/kernel/drivers/usb/gadget/g_android.ko
# === END USB MODULE FIX ===
```

4. Перезагрузка: `reboot`

### Почему firewall.sh?

`firewall.sh` запускается при каждой загрузке ДО того, как switcher пытается загрузить USB-модули. Он копирует рабочий модуль из `/system` в ramdisk, подменяя сломанный.

## Проверка

```sh
# MD5 текущего модуля (должен быть 02e19234...)
busybox md5sum /lib/modules/2.6.35.3/kernel/drivers/usb/gadget/g_android.ko

# Сломанный: b3c30a629132127204c9a47edb75ed74
# Рабочий:   02e192341bfc48929a35e52322e37a7e
```

## ADB доступ

ADB отключен по умолчанию. Для включения:

1. Положи `adbd` на SD-карту (`/mnt/extsd/tools/adbd`)
2. Скопируй `scripts/adb` в `/system/xbin/adb`
3. В Terminal Emulator набери `adb`
4. Переподключи USB-кабель
5. С компьютера: `adb devices`

## Файлы

| Файл | Описание |
|------|----------|
| `modules/g_android.ko` | Рабочий USB gadget модуль |
| `modules/arcotg_udc.ko` | USB Device Controller |
| `scripts/firewall.sh` | Патченный firewall.sh |
| `scripts/adb` | Скрипт запуска ADB |
| `docs/ANALYSIS.md` | Технический анализ (EN) |
| `docs/INSTALL.md` | Инструкция установки (EN) |

## Характеристики устройства

- **Модель**: Sony PRS-T1
- **SoC**: Freescale i.MX508 (ARM Cortex-A8)
- **ОС**: Android 2.2.1 (Froyo)
- **Ядро**: Linux 2.6.35.3
- **Дисплей**: 6" E-Ink Pearl 800x600

## Полезные ресурсы

- [Архив прошивок PRS-T1](https://github.com/user/Sony-PRS-T1) — официальные и неофициальные прошивки, recovery-образы
- [MobileRead Wiki](https://wiki.mobileread.com/wiki/PRST1) — документация сообщества
- [4PDA форум](https://4pda.to/forum/index.php?showtopic=286296) — русскоязычное сообщество

## Предупреждение

Модификация системных файлов может привести к окирпичиванию устройства. Убедись, что:
- Есть бэкап
- Знаешь как восстановить через FTDI
- Проверяешь изменения перед перезагрузкой

## Лицензия

MIT — используй на свой страх и риск.
