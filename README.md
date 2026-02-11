P1 — Calculadora (Flex + Bison)

Autora: Dana Elena Asaftei
Grau d’Enginyeria Informàtica — URV (2025)

1. Descripció general

Aquesta pràctica implementa una calculadora extensible utilitzant Flex (anàlisi lèxic) i Bison (anàlisi sintàctic i semàntic).
El projecte constitueix un mini-llenguatge interpretat, amb suport complet per a variables, tipus, operadors, funcions i comprovació semàntica estricta.

El sistema és capaç de:
    1. Avaluar expressions aritmètiques, booleanes i de strings
    2. Declarar variables tipades (int, float, bool, string)
    3. Detectar errors semàntics (tipus incorrectes, ús de variables sense inicialitzar…)
    4. Treballar amb strings: concatenació, longitud, substrings
    5. Executar funcions matemàtiques (sin, cos, tan, PI, E)
    6. Interpretar scripts complets
    7. Executar proves automàtiques per verificar el correcte funcionament
    8. L’intèrpret llegeix des d’un fitxer o de l’entrada estàndard, i imprimeix el resultat de cada sentència.

2. Organització del projecte

lexer.l -->	Anàlisi lèxic (Flex)
parser.y --> Anàlisi sintàctic i semàntic (Bison)
main.c --> Punt d’entrada
tests/ --> Proves automàtiques
run_tests.sh --> Script de testing
Makefile --> Compilació del projecte

El disseny segueix un patró modular similar al d’un intèrpret real.

3. Funcionalitats implementades

* Tipus suportats: int, float, bool, string

El sistema realitza: Conversions automàtiques quan és necessari, detecció d’errors de tipus, còpia profunda en valors de tipus string.

* Operadors
Aritmètics : +, -, *, /, %, ** (potència)

Booleans: and, or, not

Comparació: <, >, <=, >=, =, <>

Concatenació: Si algun operand és string, la resta es converteixen automàticament a string.

Exemple:
"Resultat=" + 5 + true   ->  "Resultat=5true"

* Operacions amb strings: Concatenació (+), Literals "text", LEN(s) -> longitud del string ,SUBSTR(s, i, n) -> substring a partir de posició i i longitud n

* Funcions matemàtiques: sin(x), cos(x), tan(x)

* Constants: PI, E

* Semàntica i validadors
Inclou: ús prohibit de variables sense inicialitzar, verificació de tipus en operadors, comprovació d’arguments en funcions, resultats amb el tipus correcte, gestió de memòria en strings (deep copy).

4. Compilació i execució

Compilar
make

Executar amb fitxer
./calc < arxiu.txt

Mode interactiu
./calc

5. Sistema de proves automatitzades

A tests/ s’inclouen:

tests.txt -> conjunt de proves

expected.txt -> sortida esperada

Per executar totes les proves:

./run_tests.sh


Si tot és correcte:

== Diff (expected vs actual) ==
Totes les proves PASAN


6. AFEGITS A 2a CONVOCATORIA

**Declaració prèvia obligatòria de variables
    S’ha modificat la gestió de la taula de símbols perquè totes les variables hagin de ser declarades abans del seu ús.
    Ja no es permet la creació implícita de variables quan apareixen per primer cop en una expressió o assignació.
    Si una variable s’utilitza sense haver estat declarada prèviament, es genera un error semàntic.
    També es detecta la re-declaració d’una variable ja existent.

**Implementació de tipus struct
    S’ha afegit suport per a la definició de tipus estructurats (struct), tal com indica l’enunciat.
    Es permet definir estructures amb camps de tipus simples:int, float, bool, string
    La definició de l’estructura pot anar acompanyada de la declaració de múltiples variables del mateix tipus.
    Exemple:

    struct Punto {
    int x;
    int y;
    } p1, p2;
    Internament: Es manté una taula de definicions de structs, amb el nom i la llista de camps.
    Les variables de tipus struct es diferencien clarament de les variables simples dins la taula de símbols.

**Precedències implementades exclusivament amb gramàtica
    S’han eliminat completament les directives de precedència de Bison (%left, %right, %nonassoc), tal com exigeix l’enunciat.
    Les precedències entre operadors aritmètics i booleans s’han implementat només mitjançant la definició jeràrquica de la gramàtica, assegurant:
    or < and < not
    Comparacions (<, >, <=, >=, =, !=)
    + i -
    *, /, %
    Unaris (+, -)
    Potència (**) associativa a la dreta

**Sortida i traça de resultats
    Es manté un format uniforme per a la sortida del programa:
    Expressions: tipus = valor
    Assignacions: identificador : tipus = valor
    A més, els errors semàntics es registren en un fitxer de log (parser.log) i es mostren també per pantalla amb el número de línia corresponent.