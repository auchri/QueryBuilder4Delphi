unit QueryBuilder4Delphi.Compilers.OracleCompiler;

interface

uses System.SysUtils, System.Rtti, QueryBuilder4Delphi.Query.Core,
  QueryBuilder4Delphi.Compilers.Compiler;

type
  /// <summary>
  /// Oracle SQL syntax compiler. Inherited Create returns a reference-counted ICompiler for this dialect.
  /// Compilation does not select a provider, connect, or execute SQL; server and driver capabilities still
  /// apply.
  /// </summary>
  TOracleCompiler = class(TCompiler)
  protected
    function HintComment(Query: IQuery): string;
    function SelectPrefix(Context: TCompileContext; Query: IQuery): string; override;
    function CompileWrite(Context: TCompileContext; Query: IQuery): string; override;
    constructor CreateInstance; override;
    function CompileLimit(Context: TCompileContext; Query: IQuery)
      : string; override;
    function CompileSelect(Context: TCompileContext; Query: IQuery)
      : string; override;
    function CompileInsertRows(Context: TCompileContext;
      const TableSql, Columns: string; const Inserts: TArray<TClause>)
      : string; override;
    function DateCondition(Context: TCompileContext; Clause: TClause)
      : string; override;
  public
    /// <summary>Produces the dialect random-order SQL expression.</summary>
    /// <param name="Seed">Ignored by this compiler.</param>
    /// <returns>DBMS_RANDOM.VALUE SQL.</returns>
    function CompileRandom(const Seed: TValue): string; override;
  end;

implementation

uses System.StrUtils, System.TypInfo;

function TOracleCompiler.HintComment(Query: IQuery): string;
var
  Hint: TClause;
begin
  Result := '';
  for Hint in Query.GetComponents('optimizerHint', EngineCode) do
  begin
    if Result = '' then
      Result := ' /*+';
    Result := Result + ' ' + Hint.Name;
  end;
  if Result <> '' then
    Result := Result + ' */';
end;

function TOracleCompiler.SelectPrefix(Context: TCompileContext; Query: IQuery): string;
begin
  Result := inherited SelectPrefix(Context, Query);
  Insert(HintComment(Query), Result, Length('SELECT') + 1);
end;

function TOracleCompiler.CompileWrite(Context: TCompileContext; Query: IQuery): string;
begin
  Result := inherited CompileWrite(Context, Query);
  Insert(HintComment(Query), Result, Pos(' ', Result));
end;

constructor TOracleCompiler.CreateInstance;
begin
  inherited;
  FEngineCode := TSqlDialect.Oracle.EngineCode;
  FParameterPrefix := ':p';
  FColumnAs := '';
  FTableAs := '';
  FDummyTable := 'DUAL';
  FSupportsJoinWrites := False;
end;

function TOracleCompiler.CompileLimit(Context: TCompileContext;
  Query: IQuery): string;
begin
  if UseLegacyPagination then
    Exit('');
  Result := CompileOffsetFetch(Context, Query, 'ORDER BY (SELECT 0 FROM DUAL)');
end;

function TOracleCompiler.CompileSelect(Context: TCompileContext;
  Query: IQuery): string;
var
  L: Integer;
  O: Int64;
begin
  Result := inherited CompileSelect(Context, Query);
  if not UseLegacyPagination then
    Exit;
  L := Query.GetLimit(EngineCode);
  O := Query.GetOffset(EngineCode);
  if (L = 0) and (O = 0) then
    Exit;
  if L = 0 then
    Result := 'SELECT * FROM (SELECT "results_wrapper".*, ROWNUM "row_num" FROM ('
      + Result + ') "results_wrapper") WHERE "row_num" > ' +
      Parameter(Context, O)
  else if O = 0 then
    Result := 'SELECT * FROM (' + Result + ') WHERE ROWNUM <= ' +
      Parameter(Context, L)
  else
    Result := 'SELECT * FROM (SELECT "results_wrapper".*, ROWNUM "row_num" FROM ('
      + Result + ') "results_wrapper" WHERE ROWNUM <= ' +
      Parameter(Context, O + L) + ') WHERE "row_num" > ' +
      Parameter(Context, O);
end;

function TOracleCompiler.CompileRandom(const Seed: TValue): string;
begin
  Result := 'DBMS_RANDOM.VALUE';
end;

function TOracleCompiler.CompileInsertRows(Context: TCompileContext;
  const TableSql, Columns: string; const Inserts: TArray<TClause>): string;
var
  C: TClause;
begin
  if Length(Inserts) = 1 then
    Exit(inherited CompileInsertRows(Context, TableSql, Columns, Inserts));
  Result := 'INSERT ALL';
  for C in Inserts do
    Result := Result + ' INTO ' + TableSql + Columns + ' VALUES (' +
      Parameterize(Context, C.Values) + ')';
  Result := Result + ' SELECT 1 FROM DUAL';
end;

function TOracleCompiler.DateCondition(Context: TCompileContext;
  Clause: TClause): string;
var
  Col, Part, Op, V, Fmt, ValueFmt: string;
begin
  Col := Wrap(Clause.Name);
  Part := CheckDatePart(Clause.Extra);
  Op := CheckOperator(Clause.Op);
  V := Parameter(Context, Clause.Value);
  if MatchStr(Part, ['date', 'time']) then
  begin
    if Part = 'date' then
      Fmt := 'YY-MM-DD'
    else
      Fmt := 'HH24:MI:SS';
    ValueFmt := V;
    if Clause.Value.TypeInfo <> TypeInfo(TDateTime) then
    begin
      if (Part = 'time') and (Length(Clause.Value.ToString.Split([':'])) = 2)
      then
        ValueFmt := 'HH24:MI'
      else
        ValueFmt := Fmt;
      ValueFmt := 'TO_DATE(' + V + ', ' + QuotedStr(ValueFmt) + ')';
    end;
    Exit('TO_CHAR(' + Col + ', ' + QuotedStr(Fmt) + ') ' + Op + ' TO_CHAR(' +
      ValueFmt + ', ' + QuotedStr(Fmt) + ')');
  end;
  if MatchStr(Part, ['year', 'month', 'day', 'hour', 'minute', 'second']) then
    Col := 'EXTRACT(' + UpperCase(Part) + ' FROM ' + Col + ')';
  Result := Col + ' ' + Op + ' ' + V;
end;

end.
