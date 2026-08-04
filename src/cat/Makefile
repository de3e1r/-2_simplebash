CC = gcc
CFLAGS = -std=c11 -Wall -Wextra

all: clean s21_cat test

s21_cat: s21_cat.c s21_cat.h
	$(CC) $(CFLAGS) s21_cat.c -o s21_cat

test: s21_cat
	chmod +x test_s21_cat.sh
	./test_s21_cat.sh

clean:
	rm -f s21_cat