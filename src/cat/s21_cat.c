#include "s21_cat.h"

int main(int argc, char* argv[]) {
  Config conf = parse_argc(argc, argv);
  int exit_code = 0;
  int list_num = 0;

  if (conf.error) {
    exit_code = 1;
  } else if (optind == argc) {
    process_file(stdin, &conf, &list_num);
  } else {
    for (int i = optind; i < argc && exit_code == 0; i++) {
      FILE* file = fopen(argv[i], "rb");
      if (file == NULL) {
        exit_code = 1;
      } else {
        process_file(file, &conf, &list_num);
        fclose(file);
      }
    }
  }

  return exit_code;
}

Config parse_argc(int argc, char* argv[]) {
  struct option long_opt[] = {{"number-nonblank", no_argument, 0, 'b'},
                              {"show-ends", no_argument, 0, 'E'},
                              {"squeeze-blank", no_argument, 0, 's'},
                              {"show-tabs", no_argument, 0, 'T'},
                              {"number", no_argument, 0, 'n'},
                              {0, 0, 0, 0}};

  int opt;

  Config conf = {0};

  while ((opt = getopt_long(argc, argv, "bensTtE", long_opt, NULL)) != -1) {
    switch (opt) {
      case 'b':
        conf.number_nonblank = 1;
        break;
      case 'E':
        conf.enters = 1;
        break;
      case 'n':
        conf.number = 1;
        break;
      case 's':
        conf.squeeze_blank = 1;
        break;
      case 'T':
        conf.tabs = 1;
        break;
      case 'e':
        conf.moded_enters = 1;
        break;
      case 't':
        conf.moded_tabs = 1;
        break;
      case '?':
        conf.error = 1;
        break;
    }
  }

  if (conf.number_nonblank == 1) {
    conf.number = 0;
  }

  return conf;
}

void process_file(FILE* file, Config* conf, int* list_num) {
  int blank = 0;
  int skip = 0;
  char line[2048];
  while (fgets(line, sizeof(line), file)) {
    skip = 0;
    if (conf->squeeze_blank && line[0] == '\n') {
      if (blank > 0) {
        skip = 1;
      }
      blank = 1;
    } else {
      blank = 0;
    }
    if (!skip) {
      if (conf->number_nonblank == 1 && line[0] != '\n') {
        *list_num += 1;
        printf("%6d\t", *list_num);
      } else if (conf->number == 1) {
        *list_num += 1;
        printf("%6d\t", *list_num);
      }
      for (int i = 0; line[i] != '\0'; i++) {
        if (line[i] == '\r' && line[i + 1] == '\n' && conf->enters &&
            !conf->moded_enters) {
          printf("^M");
        } else {
          nonprint_characters(line[i], conf);
        }
      }
    }
  }
}

void nonprint_characters(char c, Config* conf) {
  if (c == '\n') {
    if (conf->enters || conf->moded_enters) printf("$");
    printf("\n");
  } else if (c == '\t') {
    if (conf->tabs || conf->moded_tabs)
      printf("^I");
    else
      printf("\t");
  } else if (conf->moded_tabs || conf->moded_enters) {
    print_nonprint((unsigned char)c);
  } else {
    printf("%c", c);
  }
}
void print_nonprint(unsigned char c) {
  if (c >= 128) {
    printf("M-");
    c -= 128;
  }
  if (c < 32) {
    printf("^%c", c + 64);
  } else if (c == 127) {
    printf("^?");
  } else {
    printf("%c", c);
  }
}