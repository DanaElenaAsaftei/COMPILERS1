/* main.c — lanza el parser */
#include <stdio.h>

int yyparse(void);

int main(void) {
  return yyparse();
}
