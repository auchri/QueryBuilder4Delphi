unit QueryBuilder4Delphi.Compilers.SqliteCompiler;

interface

uses System.SysUtils, System.Rtti, QueryBuilder4Delphi.Query.Core,
  QueryBuilder4Delphi.Compilers.Compiler;

type
  /// <summary>Index directives for Sqlite table references.</summary>
  TSqliteHint = record
    /// <summary>Creates a SQLite INDEXED BY directive.</summary>
    /// <param name="IndexName">Unquoted index name.</param>
    /// <returns>A directive for WithHints.</returns>
    class function IndexedBy(const IndexName: string): ITableHint; static;
    /// <summary>Creates a SQLite NOT INDEXED directive.</summary>
    /// <returns>A directive for WithHints.</returns>
    class function NotIndexed: ITableHint; static;
  end;

  /// <summary>
  /// SQLite SQL syntax compiler. Inherited Create returns a reference-counted ICompiler for this dialect.
  /// Compilation does not select a provider, connect, or execute SQL; server and driver capabilities still
  /// apply.
  /// </summary>
  TSqliteCompiler = class(TCompiler)
  protected
    function TableWithOptions(Clause: TClause; Target: IQuery): string; override;
    constructor CreateInstance; override;
    function CompileLimit(Context: TCompileContext; Query: IQuery)
      : string; override;
    function DateCondition(Context: TCompileContext; Clause: TClause)
      : string; override;
  public
    /// <summary>Produces the dialect Boolean true literal.</summary>
    /// <returns>SQL text representing true.</returns>
    function CompileTrue: string; override;
    /// <summary>Produces the dialect Boolean false literal.</summary>
    /// <returns>SQL text representing false.</returns>
    function CompileFalse: string; override;
  end;

implementation

uses System.StrUtils;

type
  TIndexDirective = class(TInterfacedObject, ITableHint, ITableOptions)
  private
    FName: string;
  public
    constructor Create(const Name: string);
    function EngineCode: string;
    function OptionsFor(const Hints: array of ITableHint): ITableOptions;
    function IsNamedTable: Boolean;
    function GetHints: TArray<ITableHint>;
  end;

constructor TIndexDirective.Create(const Name: string);
begin
  inherited Create;
  FName := Name;
end;

function TIndexDirective.EngineCode: string;
begin
  Result := TSqlDialect.Sqlite.EngineCode;
end;

function TIndexDirective.OptionsFor(const Hints: array of ITableHint): ITableOptions;
begin
  if Length(Hints) <> 1 then
    raise EQueryException.Create('SQLite accepts one index directive per table');
  Result := Self;
end;

function TIndexDirective.GetHints: TArray<ITableHint>;
begin
  Result := TArray<ITableHint>.Create(Self);
end;

function TIndexDirective.IsNamedTable: Boolean;
begin
  Result := True;
end;

function TSqliteCompiler.TableWithOptions(Clause: TClause; Target: IQuery): string;
var
  Name: string;
begin
  if not (Clause.TableOptions is TIndexDirective) then
    Exit(inherited TableWithOptions(Clause, Target));
  if (Target <> nil) and (Target.Method = 'insert') then
    raise EQueryException.Create('SQLite INSERT targets cannot specify an index');
  Name := (Clause.TableOptions as TIndexDirective).FName;
  Result := Wrap(Clause.Name);
  if Name = '' then
    Result := Result + ' NOT INDEXED'
  else
    Result := Result + ' INDEXED BY ' + WrapValue(Name);
end;

class function TSqliteHint.IndexedBy(const IndexName: string): ITableHint;
begin
  if IndexName.Trim.IsEmpty or (IndexName = '*') then
    raise EQueryException.Create('Expected a SQLite index name');
  Result := TIndexDirective.Create(IndexName);
end;

class function TSqliteHint.NotIndexed: ITableHint;
begin
  Result := TIndexDirective.Create('');
end;

constructor TSqliteCompiler.CreateInstance;
begin
  inherited;
  FEngineCode := TSqlDialect.Sqlite.EngineCode;
  SupportsFilterClause := True;
  FLastId := 'select last_insert_rowid() as id';
  FSupportsJoinWrites := False;
end;

function TSqliteCompiler.CompileTrue: string;
begin
  Result := '1';
end;

function TSqliteCompiler.CompileFalse: string;
begin
  Result := '0';
end;

function TSqliteCompiler.CompileLimit(Context: TCompileContext;
  Query: IQuery): string;
begin
  if (Query.GetLimit(EngineCode) = 0) and (Query.GetOffset(EngineCode) > 0) then
    Exit('LIMIT -1 OFFSET ' + Parameter(Context, Query.GetOffset(EngineCode)));
  Result := inherited CompileLimit(Context, Query);
end;

function TSqliteCompiler.DateCondition(Context: TCompileContext;
  Clause: TClause): string;
var
  Col, Part, Op, V, Fmt: string;
begin
  Col := Wrap(Clause.Name);
  Part := CheckDatePart(Clause.Extra);
  Op := CheckOperator(Clause.Op);
  V := Parameter(Context, Clause.Value);
  Fmt := '';
  if Part = 'date' then
    Fmt := '%Y-%m-%d'
  else if Part = 'time' then
    Fmt := '%H:%M:%S'
  else if Part = 'year' then
    Fmt := '%Y'
  else if Part = 'month' then
    Fmt := '%m'
  else if Part = 'day' then
    Fmt := '%d'
  else if Part = 'hour' then
    Fmt := '%H'
  else if Part = 'minute' then
    Fmt := '%M';
  if Fmt <> '' then
    Exit('strftime(' + QuotedStr(Fmt) + ', ' + Col + ') ' + Op + ' cast(' + V +
      ' as text)');
  Result := Col + ' ' + Op + ' ' + V;
end;

end.
