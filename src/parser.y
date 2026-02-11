/* parser.y — P1 Calculadora */

%{
  #include <stdio.h>
  #include <stdlib.h>
  #include <string.h>
  #include <math.h>

  int yylex(void);
  void yyerror(const char *s);
  extern int yylineno;

  static FILE *plog = NULL;

  static void open_parser_log(void) {
      if (!plog) {
          plog = fopen("logs/parser.log", "a");
          if (!plog) plog = stderr;
      }
  }



  /* TIPOS  */
  struct struct_def_t;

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

  /*  COPIA SEGURA  */

  static value_t copy_val(value_t v) {
      value_t r;
      r.t = v.t;
      r.f = v.f;
      if (v.t == T_STRING && v.s != NULL)
          r.s = strdup(v.s);
      else
          r.s = NULL;
      return r;
  }

  /*  SYMTAB  */



    typedef struct {
        char  *name;
        type_t t;
    } field_t;

    typedef struct struct_def_t {
        char   *name;
        int     nfields;
        field_t fields[64];
    } struct_def_t;


    typedef struct {
      char   *name;
      int     used;

      /* Para variables simples */
      type_t  declared;
      value_t val;

      /* Para variables struct */
      struct struct_def_t *stype; /* !=NULL si es variable struct */
    } entry_t;

  static void type_error(const char *msg) {
    open_parser_log();
    fprintf(plog,"[SEMANTIC ERROR] line %d: %s\n",yylineno, msg);

    fprintf(stderr,"Error semántico en línea %d: %s\n",yylineno, msg);
    }

    #define MAXSYM 1024
    static entry_t symtab[MAXSYM];


    #define MAX_STRUCTS 64
    static struct_def_t struct_table[MAX_STRUCTS];
    static int nstructs = 0;

    static struct_def_t *current_struct = NULL;

    static struct_def_t *find_struct(const char *name) {
        for (int i = 0; i < nstructs; i++)
            if (strcmp(struct_table[i].name, name) == 0)
                return &struct_table[i];
        return NULL;
    }

    static struct_def_t *register_struct(const char *name) {
        struct_def_t *s = find_struct(name);
        if (s) return s; 

        if (nstructs >= MAX_STRUCTS) {
            fprintf(stderr, "Error: tabla de structs llena\n");
            exit(1);
        }
        s = &struct_table[nstructs++];
        s->name = strdup(name);
        s->nfields = 0;
        return s;
    }

    static void add_field(struct_def_t *s, const char *fname, type_t t) {
        if (s->nfields >= 64) {
            fprintf(stderr, "Error: demasiados campos en struct %s\n", s->name);
            exit(1);
        }
        s->fields[s->nfields].name = strdup(fname);
        s->fields[s->nfields].t = t;
        s->nfields++;
    }

    static int find_symbol(const char *id) {
        for (int i = 0; i < MAXSYM; i++) {
            if (symtab[i].used && strcmp(symtab[i].name, id) == 0)
                return i;
        }
        return -1;
    }


    static int declare_symbol_simple(const char *id, type_t t) {
        int idx = find_symbol(id);
        if (idx != -1) {
            char msg[256];
            snprintf(msg, sizeof(msg), "variable '%s' redeclarada", id);
            type_error(msg);
            return idx;
    }

    for (int i = 0; i < MAXSYM; i++) {
        if (!symtab[i].used) {
            symtab[i].used = 1;
            symtab[i].name = strdup(id);

            symtab[i].declared = t;
            symtab[i].val.t = T_UNDEF;   
            symtab[i].val.f = 0.0;
            symtab[i].val.s = NULL;

            symtab[i].stype = NULL;      
            return i;
        }
    }

    fprintf(stderr, "[symtab] Tabla llena\n");
    exit(1);
    }


static int declare_symbol_struct(const char *id, struct struct_def_t *stype) {
    int idx = find_symbol(id);
    if (idx != -1) {
        char msg[256];
        snprintf(msg, sizeof(msg), "variable '%s' redeclarada", id);
        type_error(msg);
        return idx;
    }

    for (int i = 0; i < MAXSYM; i++) {
        if (!symtab[i].used) {
            symtab[i].used = 1;
            symtab[i].name = strdup(id);

            symtab[i].declared = T_UNDEF;
            symtab[i].val.t = T_UNDEF;
            symtab[i].val.f = 0.0;
            symtab[i].val.s = NULL;

            symtab[i].stype = stype;   
            return i;
        }
    }

    fprintf(stderr, "[symtab] Tabla llena\n");
    exit(1);
    }

static int require_declared(const char *id) {
    int idx = find_symbol(id);
    if (idx == -1) {
        char msg[256];
        snprintf(msg, sizeof(msg), "variable '%s' no declarada", id);
        type_error(msg);
        return -1;
    }
    return idx;
    }



  /*  UTILIDADES  */
  static value_t make_int(int v)     { value_t r; r.t=T_INT;    r.f=v; r.s=NULL; return r; }
  static value_t make_float(double v){ value_t r; r.t=T_FLOAT;  r.f=v; r.s=NULL; return r; }
  static value_t make_bool(int v)    { value_t r; r.t=T_BOOL;   r.f=v?1:0; r.s=NULL; return r; }
  static value_t make_string(const char *s) {
      value_t r; r.t=T_STRING; r.f=0; r.s=strdup(s); return r;
  }

  

  static char *to_string(value_t v) {
      char buf[128];
      switch (v.t) {
          case T_INT:   snprintf(buf,sizeof(buf), "%d", (int)v.f); return strdup(buf);
          case T_FLOAT: snprintf(buf,sizeof(buf), "%g", v.f); return strdup(buf);
          case T_BOOL:  return strdup(v.f!=0?"true":"false");
          case T_STRING:return strdup(v.s?v.s:"");
          default:      return strdup("<undef>");
      }
  }

  static value_t concat(value_t a, value_t b) {
      char *sa = to_string(a);
      char *sb = to_string(b);

      char *res = malloc(strlen(sa)+strlen(sb)+1);
      strcpy(res, sa); strcat(res, sb);

      free(sa); free(sb);

      return make_string(res);
  }

  static value_t do_len(value_t s) {
      if (s.t != T_STRING) { type_error("LEN requiere string"); return make_int(0); }
      return make_int(strlen(s.s));
  }

  static value_t do_substr(value_t s, value_t i, value_t j) {
      if (s.t != T_STRING) return make_string("");
      if (i.t!=T_INT || j.t!=T_INT) return make_string("");

      int start = (int)i.f;
      int len   = (int)j.f;
      int slen  = strlen(s.s);

      if (start < 0) start=0;
      if (start > slen) start=slen;
      if (len < 0) len=0;
      if (start+len > slen) len=slen-start;

      char *res = malloc(len+1);
      strncpy(res, s.s+start, len);
      res[len]='\0';

      return make_string(res);
  }

  /*  comprobadores */
  static int is_numeric(type_t t) { return t==T_INT || t==T_FLOAT; }

  static void need_numeric(value_t v, const char *op) {
      if (!is_numeric(v.t)) {
          char msg[128]; snprintf(msg,128,"operador '%s' requiere numéricos",op);
          type_error(msg);
      }
  }


static void need_bool(value_t v, const char *op) {
    /* Aceptamos booleanos *y* numéricos (0=false, !=0=true) */
    if (v.t == T_BOOL || is_numeric(v.t)) return;

    char msg[128];
    snprintf(msg,128,"operador '%s' requiere booleanos (o numéricos interpretados como booleanos)", op);
    type_error(msg);
}

  static const char* type_name(type_t t) {
      switch (t) {
          case T_INT:    return "int";
          case T_FLOAT:  return "float";
          case T_BOOL:   return "bool";
          case T_STRING: return "string";
          default:       return "undef";
      }
  }

  static void print_value(value_t v) {
      switch (v.t) {
          case T_INT:    printf("%d", (int)v.f); break;
          case T_FLOAT:  printf("%g", v.f); break;
          case T_BOOL:   printf("%s", (v.f != 0) ? "true" : "false"); break;
          case T_STRING: printf("%s", (v.s ? v.s : "")); break;
          default:       printf("<undef>"); break;
      }
  }

  static void print_expr_result(value_t v) {
      printf("%s = ", type_name(v.t));
      print_value(v);
      printf("\n");
  }


  static void print_assignment(const char *name, value_t v) {
      printf("%s : %s = ", name, type_name(v.t));
      print_value(v);
      printf("\n");
  }



%}

%union {
  int    ival;
  double fval;
  char  *sval;
  value_t v;
}

%token KW_INT KW_FLOAT KW_STRING KW_BOOL KW_STRUCT
%token TRUE_LIT FALSE_LIT
%token FN_SIN FN_COS FN_TAN FN_LEN FN_SUBSTR
%token CONST_PI CONST_E
%token OP_NOT OP_AND OP_OR
%token OP_POW OP_ASSIGN OP_LE OP_GE OP_NE OP_EQ
%token <ival> INT_LIT
%token <fval> FLOAT_LIT
%token <sval> STRING_LIT
%token <sval> IDENT
%token LEX_ERROR

%type <v> expr or_expr and_expr not_expr cmp_expr add_expr mul_expr pow_expr atom 
%type <ival> type_kw


%%

program : | program stmt ;

stmt
  : expr ';' {
      open_parser_log();

      char *vtxt = to_string($1);
      fprintf(plog,
              "L%d: stmt -> expr ; (type=%s, value=%s)\n",
              yylineno, type_name($1.t), vtxt);
      free(vtxt);


      print_expr_result($1);


      if ($1.t == T_STRING && $1.s) free($1.s);
    }

  | IDENT OP_ASSIGN expr ';' {
      open_parser_log();

      char *vtxt = to_string($3);
      fprintf(plog,
              "L%d: stmt -> IDENT := expr ; (id=%s, type=%s, value=%s)\n",
              yylineno, $1, type_name($3.t), vtxt);
      free(vtxt);

      int idx = require_declared($1);

      if (idx != -1) {
          if (symtab[idx].stype != NULL) {
              char msg[256];
              snprintf(msg, sizeof(msg),
                       "no se puede asignar una expresión simple a la variable struct '%s'", $1);
              type_error(msg);
          } else {
              if (symtab[idx].declared != T_UNDEF && symtab[idx].declared != $3.t) {
                  char msg[256];
                  snprintf(msg, sizeof(msg),
                           "asignación incompatible: '%s' es %s pero la expresión es %s",
                           $1, type_name(symtab[idx].declared), type_name($3.t));
                  type_error(msg);
              } else {
                  symtab[idx].val = copy_val($3);
              }

              print_assignment($1, $3);
          }
      }

      free($1);
      if ($3.t == T_STRING && $3.s) free($3.s);
    }



  | KW_INT IDENT ';' {
      open_parser_log();
      fprintf(plog, "L%d: stmt -> int %s ;\n", yylineno, $2);
      declare_symbol_simple($2, T_INT);
      free($2);
    }
  | KW_FLOAT IDENT ';' {
      open_parser_log();
      fprintf(plog, "L%d: stmt -> float %s ;\n", yylineno, $2);
      declare_symbol_simple($2, T_FLOAT);
      free($2);
    }
  | KW_BOOL IDENT ';' {
      open_parser_log();
      fprintf(plog, "L%d: stmt -> bool %s ;\n", yylineno, $2);
      declare_symbol_simple($2, T_BOOL);
      free($2);
    }
  | KW_STRING IDENT ';' {
      open_parser_log();
      fprintf(plog, "L%d: stmt -> string %s ;\n", yylineno, $2);
      declare_symbol_simple($2, T_STRING);
      free($2);
    }


  | struct_def 
  ;





expr : or_expr { $$=copy_val($1); };

or_expr
  : and_expr { $$=copy_val($1); }
  | or_expr OP_OR and_expr {
      need_bool($1,"or"); need_bool($3,"or");
      $$ = make_bool(($1.f!=0)||($3.f!=0));
    }
  ;

and_expr
  : not_expr { $$=copy_val($1); }
  | and_expr OP_AND not_expr {
      need_bool($1,"and"); need_bool($3,"and");
      $$ = make_bool(($1.f!=0)&&($3.f!=0));
    }
  ;

not_expr
  : cmp_expr { $$=copy_val($1); }
  | OP_NOT not_expr { need_bool($2,"not"); $$ = make_bool($2.f==0); }
  ;

cmp_expr
  : add_expr { $$=copy_val($1); }
  | cmp_expr '<' add_expr  { $$=make_bool($1.f<$3.f); }
  | cmp_expr '>' add_expr  { $$=make_bool($1.f>$3.f); }
  | cmp_expr OP_LE add_expr{ $$=make_bool($1.f<=$3.f); }
  | cmp_expr OP_GE add_expr{ $$=make_bool($1.f>=$3.f); }
  | cmp_expr OP_EQ add_expr{ $$=make_bool(fabs($1.f-$3.f)<1e-12); }
  | cmp_expr OP_NE add_expr{ $$=make_bool(!(fabs($1.f-$3.f)<1e-12)); }
  ;

add_expr
  : add_expr '+' mul_expr {
      if ($1.t==T_STRING || $3.t==T_STRING)
          $$ = concat($1,$3);
      else {
          need_numeric($1,"+");
          need_numeric($3,"+");
          $$ = make_float($1.f + $3.f);
      }
    }
  | add_expr '-' mul_expr {
      if ($1.t==T_STRING || $3.t==T_STRING)
          $$ = make_string("");
      else {
          need_numeric($1,"-");
          need_numeric($3,"-");
          $$ = make_float($1.f - $3.f);
      }
    }

  /* unarios + y - (MISMA precedencia que + y - binarios, como pide el enunciado) */
  | '+' mul_expr { need_numeric($2,"+"); $$ = copy_val($2); }
  | '-' mul_expr { need_numeric($2,"-"); $$ = make_float(-$2.f); }
  | mul_expr { $$=copy_val($1); }
  ;

mul_expr
  : mul_expr '*' pow_expr { need_numeric($1,"*"); need_numeric($3,"*"); $$=make_float($1.f*$3.f); }
  | mul_expr '/' pow_expr { need_numeric($1,"/"); need_numeric($3,"/"); $$=make_float($1.f/$3.f); }
  | mul_expr '%' pow_expr { need_numeric($1,"%"); need_numeric($3,"%"); $$=make_int((int)$1.f%(int)$3.f); }
  | pow_expr              { $$=copy_val($1); }
  ;

pow_expr
  : atom { $$=copy_val($1); }
  | atom OP_POW pow_expr {
      need_numeric($1,"**"); need_numeric($3,"**");
      $$=make_float(pow($1.f,$3.f));
    }
  ;


atom
  : INT_LIT     { $$ = make_int($1); }
  | FLOAT_LIT   { $$ = make_float($1); }
  | TRUE_LIT    { $$ = make_bool(1); }
  | FALSE_LIT   { $$ = make_bool(0); }

  | STRING_LIT {
      char *raw = $1;
      raw[strlen(raw)-1] = '\0';
      $$ = make_string(raw+1);
      free($1);
    }

  | CONST_PI { $$ = make_float(3.14159265358979323846); }
  | CONST_E  { $$ = make_float(2.71828182845904523536); }

  | '(' expr ')' { $$=copy_val($2); }

  | IDENT {
      int idx = require_declared($1);

      if (idx == -1) {
          $$ = make_int(0); /* dummy */
      } else {
          if (symtab[idx].stype != NULL) {
              char msg[256];
              snprintf(msg, sizeof(msg),
                       "no se puede usar la variable struct '%s' como expresión simple", $1);
              type_error(msg);
              $$ = make_int(0);
          } else if (symtab[idx].val.t == T_UNDEF) {
              char msg[256];
              snprintf(msg, sizeof(msg), "uso de variable '%s' sin inicializar", $1);
              type_error(msg);
              $$ = make_int(0);
          } else {
              $$ = copy_val(symtab[idx].val);
          }
      }

      free($1);
    }
  | FN_LEN '(' expr ')' { $$ = do_len($3); }

| FN_SUBSTR '(' expr ';' expr ';' expr ')' {
    $$ = do_substr($3, $5, $7);
  }


  | FN_SIN '(' expr ')' { need_numeric($3,"sin"); $$ = make_float(sin($3.f)); }
  | FN_COS '(' expr ')' { need_numeric($3,"cos"); $$ = make_float(cos($3.f)); }
  | FN_TAN '(' expr ')' { need_numeric($3,"tan"); $$ = make_float(tan($3.f)); }
  ;

struct_def
  : KW_STRUCT IDENT
    {
      current_struct = register_struct($2);
      open_parser_log();
      fprintf(plog, "[struct] begin %s\n", $2);
    }
    '{' struct_fields '}' struct_var_list ';'
    {
      open_parser_log();
      fprintf(plog, "[struct] end %s (fields=%d)\n", $2, current_struct ? current_struct->nfields : -1);

      free($2);
      current_struct = NULL;
    }
  ;
struct_fields
  : /* vacío */
  | struct_fields struct_field
  ;

struct_field
  : type_kw IDENT ';'
    {
      /* type_kw devuelve un type_t “codificado” en int */
      add_field(current_struct, $2, (type_t)$1);
      open_parser_log();
      fprintf(plog, "  [field] %s : %s\n", $2, type_name((type_t)$1));
      free($2);
    }
  ;

type_kw
  : KW_INT    { $$ = (int)T_INT; }
  | KW_FLOAT  { $$ = (int)T_FLOAT; }
  | KW_BOOL   { $$ = (int)T_BOOL; }
  | KW_STRING { $$ = (int)T_STRING; }
  ;

struct_var_list
  : IDENT
    {
      declare_symbol_struct($1, current_struct);
      open_parser_log();
      fprintf(plog, "  [struct-var] %s : struct %s\n", $1, current_struct->name);
      free($1);
    }
  | struct_var_list ',' IDENT
    {
      declare_symbol_struct($3, current_struct);
      open_parser_log();
      fprintf(plog, "  [struct-var] %s : struct %s\n", $3, current_struct->name);
      free($3);
    }
  ;
%%

void yyerror(const char *s) {
  fprintf(stderr,"Error sintáctico en línea %d: %s\n",yylineno,s);
}