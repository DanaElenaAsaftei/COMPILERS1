#  Makefile P1 (Compiladors) 


CC      := gcc
CFLAGS  := -Wall -Wextra -O2
LDFLAGS := -lfl -lm

SRC := src

.PHONY: all clean lexer-test tests

all: calc

calc: $(SRC)/parser.tab.c $(SRC)/lexer.c $(SRC)/main.c
	$(CC) $(CFLAGS) -o $@ $(SRC)/parser.tab.c $(SRC)/lexer.c $(SRC)/main.c $(LDFLAGS)
	mkdir -p logs

$(SRC)/lexer.c: $(SRC)/lexer.l $(SRC)/parser.tab.h
	flex -o $@ $<

$(SRC)/parser.tab.c $(SRC)/parser.tab.h: $(SRC)/parser.y
	bison -d -o $(SRC)/parser.tab.c $(SRC)/parser.y

lexer-test:
	flex -o $(SRC)/lexer.c $(SRC)/lexer.l
	$(CC) -DTEST_LEXER -o lexer_test $(SRC)/lexer.c -lfl
	mkdir -p logs

clean:
	rm -f $(SRC)/parser.tab.* $(SRC)/lexer.c calc lexer_test
	rm -f tests/out.txt tests/out.lf.txt tests/expected.lf.txt
	rm -rf logs

tests: calc
	@./run_tests.sh
