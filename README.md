# Fieldnote · CSV Quality Workbench

Fieldnote inspects delimited datasets before they enter a database, ETL pipeline or reporting system. It is a local desktop tool for checking column consistency, removing exact duplicates, normalizing whitespace and exporting invalid records for investigation. It operates on actual input files rather than generated analytics.

![Fieldnote with a sample dataset](docs/media/screenshot.png)

## Run

Java 17 or newer is required. No Maven, external libraries, internet connection or database is needed. Extract the distribution and run `run.bat` on Windows or `sh run.sh` on Linux/macOS. To rebuild the supplied JAR, use `build.bat` or `sh build.sh` with a JDK.

Open or drop a UTF-8 CSV/TSV file on the import button. Inspect the column profile under the data grid. Choose rules, apply them to the original dataset and export the result to a new path. The search field filters the visible preview, not the underlying dataset. To export an exception report, select a column and validation rule, then isolate invalid records.

## Data model and parsing

`Engine.Data` holds the header, rectangular records and detected delimiter. The parser reads quoted fields character by character. It handles escaped double quotes, delimiters embedded in quotes, quoted newlines, CRLF and a UTF-8 BOM. The first record is treated as the header; a record with an inconsistent field count is rejected rather than silently shifted into the wrong columns.

The parser uses a small state machine:

```java
if (q) {
    if (c == '"') {
        if (i + 1 < s.length() && s.charAt(i + 1) == '"') {
            b.append('"');
            i++;
        } else {
            q = false;
            closed = true;
        }
    } else b.append(c);
}
```

This separates literal content inside a quoted field from structural separators. Delimiter detection counts unquoted occurrences of comma, semicolon and tab in the first record.

## Quality checks

The profiler reports blank fields, unique nonblank values, repeated nonblank values and an inferred data type. A column is numeric only if every nonblank value parses as `BigDecimal`, and a date only if every nonblank value parses as ISO `LocalDate`. Mixed columns remain text. This is inference, not an externally supplied schema.

Explicit validation supports decimal numbers, ISO dates, required values and basic email syntax. Invalid rows can be exported separately. Email validation checks format only, not deliverability or ownership.

The cleaning pipeline starts from the immutable original data on every invocation. Whitespace normalization is optional, exact duplicate detection uses a `HashSet<List<String>>`, and missing-value removal is restricted to the selected field. Output is serialized using the input delimiter and escaped with standard CSV quoting. Export refuses existing paths.

## Reproducible workflow

Open `examples/customers.csv`. It contains six records, including one duplicate, a blank region and one nonnumeric amount. Apply whitespace trimming and exact deduplication to obtain five records. Select `Amount` with the `Number` validation rule to isolate the single invalid amount. Reset to return to the original records.

## Code organization

| File | Responsibility |
|:---|:---|
| `Engine.java` | Parsing, profiling, immutable data representation, transformation and serialization |
| `Main.java` | Import workflow, preview, column selection and export |
| `Ui.java` | Swing controls, file selection, drag and drop, asynchronous import |
| `examples/customers.csv` | Small reproducible input |

For input length L, parsing and serialization take O(L) time. Profiling and cleaning traverse the cells, with expected O(1) hash lookup per distinct value or record, plus string hashing costs. The implementation keeps input and output in memory; it is not a streaming warehouse ingestion engine.

## Boundaries

Inputs are limited to 30 MB and 256 columns. The grid previews the first 20,000 records; transformations and exports operate on the full loaded dataset. Large datasets can temporarily slow profiling and rendering. Delimiter detection is heuristic. Spreadsheet formula-like values are preserved literally, so inspect untrusted exports before opening them in a spreadsheet. The tool does not infer business rules or silently coerce mixed values.
