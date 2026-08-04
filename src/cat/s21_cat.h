#ifndef S21_CAT_H
#define S21_CAT_H

#include <getopt.h>
#include <stdio.h>
#include <unistd.h>

typedef struct Config {
  int number_nonblank;
  int enters;
  int number;
  int squeeze_blank;
  int tabs;
  int error;
  int moded_enters;
  int moded_tabs;
} Config;

void process_file(FILE* file, Config* conf, int* list_num);
Config parse_argc(int argc, char* argv[]);
void nonprint_characters(char c, Config* conf);
void print_nonprint(unsigned char c);

#endif