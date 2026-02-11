%{
  #include <stdio.h>
  #include <stdlib.h>
  #include <string.h>

  /* === misma definición de tipos que en parser.y === */
  typedef enum {
      T_INT,
      T_FLOAT,
      T_BOOL,
      T_STRING,
      T_UNDEF
  } type_t;

  typedef struct {
      type_t t;
      double f;
      char  *s;
  } value_t;

  #ifdef TEST_LEXER
    enum {
      KW_INT = 256, KW_FLOAT, KW_STRING, KW_BOOL,
      TRUE_LIT, FALSE_LIT, KW_STRUCT,
      FN_SIN, FN_COS, FN_TAN, FN_LEN, FN_SUBSTR,
      CONST_PI, CONST_E,
      OP_NOT, OP_AND, OP_OR,
      OP_POW, OP_ASSIGN, OP_LE, OP_GE, OP_NE, OP_EQ,
      FLOAT_LIT, STRING_LIT, IDENT,
      INT_LIT, LEX_ERROR
    };

    typedef union {
      int    ival;
      double fval;
      char  *sval;
      value_t v;
    } YYSTYPE;

    YYSTYPE yylval;
  #else
    #include "parser.tab.h"
  #endif

  static FILE *logf = NULL;
  static void open_log_once(void) {
    if (!logf) {
      logf = fopen("logs/lexer.log", "a");
      if (!logf) logf = stderr;
    }
  }
%}

/* Opciones */
%option noyywrap
%option yylineno
%option nounput noinput
%option never-interactive

/* Estado para comentario de bloque */
%x COMMENT

/* Macros */
DIGIT      [0-9]
INT        {DIGIT}+
EXP        [eE][+-]?{DIGIT}+
REAL1      {DIGIT}+"."{DIGIT}+({EXP})?
REAL2      {DIGIT}+"."({EXP})?
REAL3      "."{DIGIT}+({EXP})?
REAL4      {DIGIT}+{EXP}
ID_START   [A-Za-z_]
ID_CONT    [A-Za-z0-9_]
IDENT      {ID_START}{ID_CONT}*
ESC        \\([\\tnr"'])
STRING     \"([^\\\n]|{ESC})*\"
WS         [ \t\r]+
EOL        \n

%%

{WS}                        { /* nada */ }
{EOL}                       { /* yylineno ya sube */ }

"//".*                      { /* nada */ }
"#".*                       { /* nada */ }

"/*"                        { BEGIN(COMMENT); }
<COMMENT>"*/"               { BEGIN(INITIAL); }
<COMMENT>{EOL}              { /* contar línea */ }
<COMMENT>[^*\n]+            { /* x */ }
<COMMENT>\*+[^*/\n]         { /* x */ }
<COMMENT>\*+                { /* x */ }

"int"                       { open_log_once(); fprintf(logf,"KW int @%d\n",yylineno);    return KW_INT;    }
"float"                     { open_log_once(); fprintf(logf,"KW float @%d\n",yylineno);  return KW_FLOAT;  }
"string"                    { open_log_once(); fprintf(logf,"KW string @%d\n",yylineno); return KW_STRING; }
"bool"                      { open_log_once(); fprintf(logf,"KW bool @%d\n",yylineno);   return KW_BOOL;   }

"true"                      { open_log_once(); fprintf(logf,"TRUE @%d\n",yylineno);  return TRUE_LIT; }
"false"                     { open_log_once(); fprintf(logf,"FALSE @%d\n",yylineno); return FALSE_LIT; }

"struct"                    { open_log_once(); fprintf(logf,"KW struct @%d\n",yylineno); return KW_STRUCT; }

"sin"                       { open_log_once(); fprintf(logf,"FN sin @%d\n",yylineno);    return FN_SIN; }
"cos"                       { open_log_once(); fprintf(logf,"FN cos @%d\n",yylineno);    return FN_COS; }
"tan"                       { open_log_once(); fprintf(logf,"FN tan @%d\n",yylineno);    return FN_TAN; }
([Ll][Ee][Nn])              { open_log_once(); fprintf(logf,"FN LEN @%d\n",yylineno);    return FN_LEN; }
([Ss][Uu][Bb][Ss][Tt][Rr])  { open_log_once(); fprintf(logf,"FN SUBSTR @%d\n",yylineno); return FN_SUBSTR; }
([Pp][Ii])                  { open_log_once(); fprintf(logf,"CONST PI @%d\n",yylineno);  return CONST_PI; }
([Ee])                      { open_log_once(); fprintf(logf,"CONST E @%d\n",yylineno);   return CONST_E; }

"not"                       { open_log_once(); fprintf(logf,"OP not @%d\n",yylineno); return OP_NOT; }
"and"                       { open_log_once(); fprintf(logf,"OP and @%d\n",yylineno); return OP_AND; }
"or"                        { open_log_once(); fprintf(logf,"OP or @%d\n",yylineno);  return OP_OR; }

"**"                        { open_log_once(); fprintf(logf,"OP ** @%d\n",yylineno); return OP_POW; }
":="                        { open_log_once(); fprintf(logf,"OP := @%d\n",yylineno);  return OP_ASSIGN; }
"<="                        { open_log_once(); fprintf(logf,"OP <= @%d\n",yylineno);  return OP_LE; }
">="                        { open_log_once(); fprintf(logf,"OP >= @%d\n",yylineno);  return OP_GE; }
"<>"                        { open_log_once(); fprintf(logf,"OP <> @%d\n",yylineno);  return OP_NE; }
"="                         { open_log_once(); fprintf(logf,"OP =  @%d\n",yylineno);  return OP_EQ; }

"+"                         { return '+'; }
"-"                         { return '-'; }
"*"                         { return '*'; }
"/"                         { return '/'; }
"%"                         { return '%'; }
"<"                         { return '<'; }
">"                         { return '>'; }
"("                         { return '('; }
")"                         { return ')'; }
"{"                         { return '{'; }
"}"                         { return '}'; }
";"                         { return ';'; }
","                         { return ','; }
"."                         { return '.'; }

{REAL1}|{REAL2}|{REAL3}|{REAL4} {
    open_log_once();
    fprintf(logf,"REAL %s @%d\n", yytext, yylineno);
    /* El parser espera <fval> en FLOAT_LIT */
    yylval.fval = strtod(yytext, NULL);
    return FLOAT_LIT;
}


{INT} {
    open_log_once();
    fprintf(logf,"INT %s @%d\n", yytext, yylineno);
    /* El parser espera <ival> en INT_LIT */
    yylval.ival = atoi(yytext);
    return INT_LIT;
}


{STRING} {
    open_log_once();
    fprintf(logf,"STRING %s @%d\n", yytext, yylineno);
    yylval.sval = strdup(yytext);
    return STRING_LIT;
}

{IDENT} {
    open_log_once();
    fprintf(logf,"IDENT %s @%d\n", yytext, yylineno);
    yylval.sval = strdup(yytext);
    return IDENT;
}

<<EOF>>    { return 0; }

. {
    open_log_once();
    fprintf(logf,"LEXERR '%s' @%d\n", yytext, yylineno);
    return LEX_ERROR;
}

%%

#ifdef TEST_LEXER
int main(void){
  int t;
  while ((t = yylex())) {
    printf("Token=%d\tTexto=%s\tLinea=%d\n", t, yytext, yylineno);
  }
  return 0;
}
#endif
