#include "s21_grep.h"

int main(int argc, char* argv[]) {
  Config conf = {0};
  int cap = 0, count = 0, exit_code = 0;
  char** patterns = NULL;

  exit_code = parse_options(argc, argv, &conf, &patterns, &cap, &count);

  if (exit_code == 0) {
    if (conf.e == 0 && conf.f == 0) {
      patterns = realloc(patterns, (cap + 1) * sizeof(char*));
      patterns[count++] = argv[optind++];
    }

    regex_t* regex = malloc(count * sizeof(regex_t));
    for (int i = 0; i < count; i++) {
      regcomp(&regex[i], patterns[i], REG_NEWLINE | conf.i);
    }

    int file_counts = argc - optind;
    for (int i = optind; i < argc && exit_code == 0; i++) {
      FILE* file = fopen(argv[i], "rb");
      if (file == NULL && conf.s == 0) {
        fprintf(stderr, "s21_grep: %s: No such file or directory\n", argv[i]);
        exit_code = 1;
      } else if (file != NULL) {
        process_file(file, &conf, regex, count, argv[i], file_counts);
        fclose(file);
      }
    }

    for (int i = 0; i < count; i++) regfree(&regex[i]);
    free(regex);
  }

  if (conf.f) {
    for (int i = 0; i < count; i++) free(patterns[i]);
  }
  free(patterns);
  return exit_code;
}

int parse_options(int argc, char* argv[], Config* conf, char*** patterns,
                  int* cap, int* count) {
  int opt;
  int error = 0;

  while ((opt = getopt(argc, argv, "e:ivclnhsf:o")) != -1) {
    switch (opt) {
      case 'e':
        conf->e = 1;
        *patterns = realloc(*patterns, (*cap + 1) * sizeof(char*));
        (*patterns)[(*count)++] = optarg;
        *cap += 1;
        break;
      case 'i':
        conf->i = REG_ICASE;
        break;
      case 'v':
        conf->v = 1;
        break;
      case 'c':
        conf->c = 1;
        break;
      case 'l':
        conf->l = 1;
        break;
      case 'n':
        conf->n = 1;
        break;
      case 'h':
        conf->h = 1;
        break;
      case 's':
        conf->s = 1;
        break;
      case 'f':
        conf->f = 1;
        load_pattern_file(optarg, patterns, cap, count);
        break;
      case 'o':
        conf->o = 1;
        break;
      case '?':
        error = 1;
        break;
    }
  }
  return error;
}

void load_pattern_file(const char* filepath, char*** patterns, int* cap,
                       int* count) {
  char line[2048];
  FILE* file = fopen(filepath, "r");
  if (file == NULL) return;

  while (fgets(line, sizeof(line), file)) {
    line[strcspn(line, "\n")] = '\0';
    *patterns = realloc(*patterns, (*cap + 1) * sizeof(char*));
    (*patterns)[(*count)++] = strdup(line);
    *cap += 1;
  }
  fclose(file);
}

int check_match(regex_t* patterns, int count, const char* line) {
  regmatch_t match;
  int found = 0;
  for (int i = 0; i < count && found == 0; i++) {
    if (regexec(&patterns[i], line, 1, &match, 0) == 0) {
      found = 1;
    }
  }
  return found;
}

void print_output(Config* conf, const char* line, const char* filename,
                  int line_num, int file_counts) {
  if (file_counts > 1 && conf->h == 0) {
    printf("%s:", filename);
  }
  if (conf->n) {
    printf("%d:", line_num);
  }
  printf("%s", line);
}

void print_only_matching(Config* conf, regex_t* patterns, int count,
                         const char* line, const char* filename, int line_num,
                         int file_counts) {
  int pos = 0;
  int len = (int)strlen(line);

  while (pos < len) {
    int best_start = -1, best_end = -1;
    for (int i = 0; i < count; i++) {
      regmatch_t match;
      if (regexec(&patterns[i], line + pos, 1, &match, 0) == 0) {
        int abs_start = pos + match.rm_so;
        int abs_end = pos + match.rm_eo;
        if (best_start == -1 || abs_start < best_start ||
            (abs_start == best_start && abs_end > best_end)) {
          best_start = abs_start;
          best_end = abs_end;
        }
      }
    }
    if (best_start == -1) break;
    if (best_end > best_start) {
      if (file_counts > 1 && conf->h == 0) printf("%s:", filename);
      if (conf->n) printf("%d:", line_num);
      printf("%.*s\n", best_end - best_start, line + best_start);
    }
    pos = best_end;
    if (best_end == best_start) pos++;
  }
}

void process_file(FILE* file, Config* conf, regex_t* patterns, int count,
                  const char* filename, int file_counts) {
  int counter = 0, matches = 0, one_found = 0;
  char line[2048];

  while (fgets(line, sizeof(line), file) && one_found == 0) {
    counter++;
    int matched = check_match(patterns, count, line);
    if (conf->v) matched = !matched;

    if (matched) {
      if (conf->l) {
        printf("%s\n", filename);
        one_found = 1;
      } else if (conf->c) {
        matches++;
      } else if (conf->o) {
        print_only_matching(conf, patterns, count, line, filename, counter,
                            file_counts);
      } else {
        print_output(conf, line, filename, counter, file_counts);
      }
    }
  }

  if (conf->c && !conf->l) {
    if (file_counts > 1 && conf->h == 0) {
      printf("%s:", filename);
    }
    printf("%d\n", matches);
  }
}
