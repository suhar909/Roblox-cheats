#include <iostream>
#include <string>
#include <vector>
#include <conio.h>
#include <windows.h>

using namespace std;

// Пароль для разблокировки
const string CORRECT_PASSWORD = "5368";

// Красная смерть с косой (выделена красным цветом через Windows API)
const char* DEATH[] = {
    "           ;::::;",
    "         ;::::: :;",
    "       ;:::::'   :;",
    "      ;:::::;     ;.",
    "     ,:::::'       ;           OOO\\",
    "     ::::::;       ;          OOOOOO\\",
    "     ;:::::;       ;         OOOOOOOO",
    "    ,;::::::;     ;'         / OOOOOOO",
    "  ;:::::::::`. ,,,;.        /  / DOOOOOO",
    ".';:::::::::::::::::;,     /  /     DOOOO",
    ",::::::;::::::;;;;::::;,   /  /        DOOO",
    ";`::::::`'::::::;;;::::: ,#/  /          DOOO",
    ":`:::::::`;::::::;;::: ;::#  /            DOOO",
    "::`:::::::`;:::::::: ;::::# /              DOO",
    "`:`:::::::`;:::::: ;::::::#/               DOO",
    " :::`:::::::`;; ;:::::::::##                OO",
    " ::::`:::::::`;::::::::;:::#                OO",
    " `:::::`::::::::::::;'`:;::#                O",
    "  `:::::`::::::::;' /  / `:#",
    "   ::::::`:::::;'  /  /   `#",
    "unknown"
};

int main() {
    // Очистка экрана
    system("cls");

    // Устанавливаем красный цвет текста
    HANDLE hConsole = GetStdHandle(STD_OUTPUT_HANDLE);
    SetConsoleTextAttribute(hConsole, FOREGROUND_RED); // Только красный канал

    // Выводим смерть с косой
    for (const char* line : DEATH) {
        cout << line << endl;
    }

    // Возвращаем белый цвет для остального текста
    SetConsoleTextAttribute(hConsole, FOREGROUND_RED | FOREGROUND_GREEN | FOREGROUND_BLUE);

    // Запрашиваем пароль
    cout << "\n\nВведите пароль: ";
    string password;
    cin >> password;

    if (password == CORRECT_PASSWORD) {
        cout << "\nДоступ разрешен." << endl;
    } else {
        cout << "\nНеверный пароль." << endl;
    }

    return 0;
}
