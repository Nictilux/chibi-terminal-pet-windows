# Chibi Terminal Pet

Сяо и Венти гуляют вдоль нижнего края вкладки Windows Terminal, садятся и засыпают. Под анимацию выделено место ниже текста PowerShell.

## Скачать

**[Скачать ZIP для Windows](https://github.com/Nictilux/chibi-terminal-pet-windows/releases/latest/download/chibi-terminal-pet-windows.zip)**

1. Распакуй ZIP и запусти `setup.cmd`. Для импорта спрайтов нужен интернет.
2. Полностью перезапусти Windows Terminal версии 1.24 или новее.
3. Нажми стрелку рядом с **+** и выбери **Chibi - Xiao** или **Chibi - Venti**.

Если PowerShell блокирует скачанные скрипты, открой свойства ZIP, отметь **Разблокировать**, если такой пункт есть, и распакуй архив заново.

## Как выглядит

Превью демонстрируют установленные кадры персонажей и оформление профилей.

![Сяо гуляет по нижнему краю вкладки PowerShell](xiao-preview.png)

![Венти спит рядом с приглашением PowerShell](venti-preview.png)

## Запуск

Чтобы установить только одного персонажа, открой PowerShell в папке проекта, [импортируй нужного персонажа](#импортировать-сяо-или-венти) и выполни:

```powershell
.\chibi.cmd --install
```

Полностью перезапусти Windows Terminal. Импортированные персонажи появятся в меню рядом с кнопкой **+**. Для выбора из PowerShell запусти скрипт в папке проекта:

```powershell
.\chibi.cmd
.\chibi.cmd --pet xiao
.\chibi.cmd --pet venti
.\chibi.cmd --list
```

Для короткой команды в текущей сессии задай псевдоним из папки проекта:

```powershell
Set-Alias chibi (Resolve-Path .\chibi.cmd).Path
chibi --pet xiao
```

Команда открывает в Windows Terminal новую вкладку с PowerShell и выбранным персонажем. Вкладка анимируется средствами Windows Terminal. Отдельной службы, процесса питомца и автозапуска нет. У открытой вкладки с питомцем есть дополнительная графическая нагрузка.

Чтобы убрать профили, выполни `.\chibi.cmd --uninstall` и перезапусти Windows Terminal.

Если Windows пометила скачанный `chibi.ps1` как полученный из Интернета и PowerShell отказался его запускать, открой и проверь исходник. Затем можешь снять эту метку командой `Unblock-File -LiteralPath .\chibi.ps1`.

## Импортировать Сяо или Венти

Скрипт скачивает четыре PNG из фиксированной версии фан-пака, проверяет SHA-256 и собирает анимацию. Для сна используется лежащая поза с маленьким `z`. Спрайты сохраняются локально в `pets/xiao` или `pets/venti`. [Исходные кадры Сяо](https://github.com/ngoc-thu/shimeji/tree/283462919bd55cf5a53ddfebd775436e1cd3e4b7/characters/XiaoCatboy) · [Исходные кадры Венти](https://github.com/ngoc-thu/shimeji/tree/283462919bd55cf5a53ddfebd775436e1cd3e4b7/characters/Genshin_Impact_Venti)

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\import-shimeji.ps1 -Character xiao
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\import-shimeji.ps1 -Character venti
.\chibi.cmd --install
```

Можно выполнить только нужную команду импорта. После установки профилей полностью перезапусти Windows Terminal.

## Новый персонаж

Добавь каталог в `pets` с коротким именем, например `rose`. Положи в него `pet.json` с отображаемым именем и уникальным GUID (его выдаёт `[guid]::NewGuid()`). Рядом положи прозрачный PNG `sprites.png` размером **80 × 24**, **120 × 30** или **240 × 60** пикселей. Сяо использует кадры **30 × 30** с ограниченной палитрой. Размести четыре одинаковых по размеру ячейки в один ряд: два кадра шага вправо, сидение и сон. Повтори `--install` и перезапусти Windows Terminal.
