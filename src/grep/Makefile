CC = gcc
CFLAGS = -std=c11 -Wall -Wextra

all: s21_grep

s21_grep: s21_grep.c s21_grep.h
	$(CC) $(CFLAGS) s21_grep.c -o s21_grep

test: s21_grep
	chmod +x test_s21_grep.sh
	./test_s21_grep.sh

clean:
	rm -f s21_grep
