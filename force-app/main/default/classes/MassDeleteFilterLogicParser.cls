public class MassDeleteFilterLogicParser {
    public static List<String> validate(String logic, Integer conditionCount) {
        List<String> errors = new List<String>();
        if (String.isBlank(logic)) return errors;

        List<String> tokens = tokenize(logic);
        if (tokens.isEmpty()) return errors;

        Set<Integer> usedConditions = new Set<Integer>();
        Map<Integer, String> levelOperator = new Map<Integer, String>();
        Integer depth     = 0;
        String  prevToken = null;
        String  lastToken = null;

        for (Integer i = 0; i < tokens.size(); i++) {
            String token = tokens[i];
            lastToken = token;

            if (token == '(') {
                depth++;
                levelOperator.remove(depth);
                if (prevToken != null
                    && prevToken != '('
                    && prevToken != 'AND'
                    && prevToken != 'OR') {
                    errors.add('Unexpected "(" after "' + prevToken + '"');
                }
            } else if (token == ')') {
                depth--;
                if (depth < 0) {
                    errors.add('Unexpected closing parenthesis ")"');
                    depth = 0;
                }
                // ) cannot follow an operator or (
                if (prevToken == 'AND' || prevToken == 'OR' || prevToken == '(') {
                    errors.add('Unexpected ")" after "' + prevToken + '"');
                }
            } else if (token == 'AND' || token == 'OR') {
                // Operator at start
                if (prevToken == null || prevToken == '(') {
                    errors.add('Filter logic cannot start with "' + token + '"');
                }
                // Consecutive operators
                if (prevToken == 'AND' || prevToken == 'OR') {
                    errors.add('Invalid syntax near "' + prevToken + ' ' + token + '"');
                } else {
                    if (levelOperator.containsKey(depth) && levelOperator.get(depth) != token) {
                        errors.add('Mixed operators (' + levelOperator.get(depth) + ' and ' + token + ') must be separated by parentheses');
                    } else {
                        levelOperator.put(depth, token);
                    }
                }
            } else {
                // Must be a condition number
                Integer num = parseIntSafe(token);
                if (num == null) {
                    errors.add('Unknown token: "' + token + '"');
                } else if (num < 1 || num > conditionCount) {
                    errors.add('Condition ' + num + ' does not exist (only '
                                + conditionCount + ' condition(s) defined)');
                } else {
                    usedConditions.add(num);
                }
                // Number after number or ) without operator
                if (prevToken != null
                    && prevToken != '('
                    && prevToken != 'AND'
                    && prevToken != 'OR') {
                    errors.add('Missing operator before condition "' + token + '"');
                }
            }
            prevToken = token;
        }

        // Unbalanced parentheses
        if (depth != 0) {
            errors.add('Unbalanced parentheses in filter logic');
        }

        // Trailing operator
        if (lastToken == 'AND' || lastToken == 'OR') {
            errors.add('Filter logic cannot end with "' + lastToken + '"');
        }

        // Unused conditions — every condition must appear in the logic
        for (Integer n = 1; n <= conditionCount; n++) {
            if (!usedConditions.contains(n)) {
                errors.add('Condition ' + n + ' is not referenced in Filter Logic');
            }
        }

        return errors;
    }

    public static String buildWhereClause(String logic, List<String> conditionSqls) {
        if (conditionSqls == null || conditionSqls.isEmpty()) return '';
        if (String.isBlank(logic)) {
            return String.join(conditionSqls, ' AND ');
        }

        List<String> tokens = tokenize(logic);
        MassDeleteFilterLogicParser parser =
            new MassDeleteFilterLogicParser(tokens, conditionSqls);
        return parser.parseOrExpr();
    }

    @TestVisible
    static List<String> tokenize(String logic) {
        List<String> tokens = new List<String>();
        if (String.isBlank(logic)) return tokens;

        // Pad parens so they split cleanly, then upper-case for keyword matching
        String normalized = logic.trim()
            .replaceAll('\\(', ' ( ')
            .replaceAll('\\)', ' ) ')
            .toUpperCase();

        for (String part : normalized.split('\\s+')) {
            if (String.isNotBlank(part)) {
                tokens.add(part.trim());
            }
        }
        return tokens;
    }

    private List<String> tokens;
    private List<String> sqls;
    private Integer      pos;

    private MassDeleteFilterLogicParser(List<String> tokens, List<String> sqls) {
        this.tokens = tokens;
        this.sqls   = sqls;
        this.pos    = 0;
    }

    private String peek() {
        return (pos < tokens.size()) ? tokens[pos] : null;
    }

    private String consume() {
        return tokens[pos++];
    }

    private String parseOrExpr() {
        String result = parseAndExpr();
        while (pos < tokens.size() && peek() == 'OR') {
            consume(); // consume OR
            String right = parseAndExpr();
            result = result + ' OR ' + right;
        }
        return result;
    }

    private String parseAndExpr() {
        String result = parseFactor();
        while (pos < tokens.size() && peek() == 'AND') {
            consume(); // consume AND
            String right = parseFactor();
            result = result + ' AND ' + right;
        }
        return result;
    }

    private String parseFactor() {
        String token = peek();
        if (token == '(') {
            consume();              // consume (
            String inner_exp = parseOrExpr();
            consume();              // consume )
            return '(' + inner_exp + ')';
        }
        // Otherwise: condition number
        consume();
        Integer num = Integer.valueOf(token);
        return sqls[num - 1];
    }

    @TestVisible
    static Integer parseIntSafe(String s) {
        try {
            // Reject partial matches like "1ABC"
            if (!s.isNumeric()) return null;
            return Integer.valueOf(s);
        } catch (Exception e) {
            return null;
        }
    }
}