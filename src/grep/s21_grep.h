#ifndef S21_GREP_H
#define S21_GREP_H
#define _POSIX_C_SOURCE 200809L

#include <getopt.h>
#include <regex.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

typedef struct Config {
  int e;
  int i;
  int v;
  int c;
  int l;
  int n;
  int h;
  int s;
  int f;
  int o;
} Config;

int parse_options(int argc, char* argv[], Config* conf, char*** patterns,
                  int* cap, int* count);
void load_pattern_file(const char* filepath, char*** patterns, int* cap,
                       int* count);
int check_match(regex_t* patterns, int count, const char* line);
void print_output(Config* conf, const char* line, const char* filename,
                  int line_num, int file_counts);
void print_only_matching(Config* conf, regex_t* patterns, int count,
                         const char* line, const char* filename, int line_num,
                         int file_counts);
void process_file(FILE* file, Config* conf, regex_t* patterns, int count,
                  const char* filename, int file_counts);

#endif
