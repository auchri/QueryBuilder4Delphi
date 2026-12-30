unit QueryBuilder4Delphi.Compilers.SqlServerCompiler;

interface

uses System.SysUtils, System.Rtti, QueryBuilder4Delphi.Query.Core,
  QueryBuilder4Delphi.Compilers.Compiler;

type
  /// <summary>SQL Server table hint with validated, delimited arguments.</summary>
  TSqlServerHint = class(TInterfacedObject, ITableHint)
  private
    FKeyword, FArguments: string;
    class function Token(const Keyword: string; const Arguments: string = ''): ITableHint; static;
  public
    /// <summary>Identifies the target of an optional table hint.</summary>
    /// <returns>The SQL Server engine code.</returns>
    function EngineCode: string;
    /// <summary>Builds immutable SQL Server options for one table.</summary>
    /// <param name="Hints">Ordered SQL Server hints.</param>
    /// <returns>Payload for the SQL Server compiler.</returns>
    function OptionsFor(const Hints: array of ITableHint): ITableOptions;
    /// <summary>Builds the SQL Server NoExpand table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function NoExpand: ITableHint; static;
    /// <summary>Builds the SQL Server ForceScan table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function ForceScan: ITableHint; static;
    /// <summary>Builds the SQL Server ForceSeek table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function ForceSeek: ITableHint; overload; static;
    /// <summary>Builds the SQL Server HoldLock table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function HoldLock: ITableHint; static;
    /// <summary>Builds the SQL Server NoLock table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function NoLock: ITableHint; static;
    /// <summary>Builds the SQL Server NoWait table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function NoWait: ITableHint; static;
    /// <summary>Builds the SQL Server PagLock table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function PagLock: ITableHint; static;
    /// <summary>Builds the SQL Server ReadCommitted table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function ReadCommitted: ITableHint; static;
    /// <summary>Builds the SQL Server ReadCommittedLock table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function ReadCommittedLock: ITableHint; static;
    /// <summary>Builds the SQL Server ReadPast table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function ReadPast: ITableHint; static;
    /// <summary>Builds the SQL Server ReadUncommitted table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function ReadUncommitted: ITableHint; static;
    /// <summary>Builds the SQL Server RepeatableRead table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function RepeatableRead: ITableHint; static;
    /// <summary>Builds the SQL Server RowLock table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function RowLock: ITableHint; static;
    /// <summary>Builds the SQL Server Serializable table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function Serializable: ITableHint; static;
    /// <summary>Builds the SQL Server Snapshot table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function Snapshot: ITableHint; static;
    /// <summary>Builds the SQL Server TabLock table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function TabLock: ITableHint; static;
    /// <summary>Builds the SQL Server TabLockX table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function TabLockX: ITableHint; static;
    /// <summary>Builds the SQL Server UpdLock table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function UpdLock: ITableHint; static;
    /// <summary>Builds the SQL Server XLock table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function XLock: ITableHint; static;
    /// <summary>Builds the SQL Server KeepIdentity table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function KeepIdentity: ITableHint; static;
    /// <summary>Builds the SQL Server KeepDefaults table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function KeepDefaults: ITableHint; static;
    /// <summary>Builds the SQL Server IgnoreConstraints table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function IgnoreConstraints: ITableHint; static;
    /// <summary>Builds the SQL Server IgnoreTriggers table hint.</summary>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function IgnoreTriggers: ITableHint; static;
    /// <summary>Builds the SQL Server Index table hint.</summary>
    /// <param name="IndexName">Unquoted index identifier.</param>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function Index(const IndexName: string): ITableHint; overload; static;
    /// <summary>Builds the SQL Server Index table hint.</summary>
    /// <param name="Indexes">Index names or numeric IDs in access order.</param>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function Index(const Indexes: array of string): ITableHint; overload; static;
    /// <summary>Builds the SQL Server ForceSeek table hint.</summary>
    /// <param name="IndexName">Unquoted index identifier.</param>
    /// <param name="Columns">Ordered leading index key names.</param>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function ForceSeek(const IndexName: string; const Columns: array of string): ITableHint; overload; static;
    /// <summary>Builds the SQL Server Index table hint.</summary>
    /// <param name="IndexId">Numeric index identifier.</param>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function Index(IndexId: Integer): ITableHint; overload; static;
    /// <summary>Builds the SQL Server Index table hint.</summary>
    /// <param name="Indexes">Index names or numeric IDs in access order.</param>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function Index(const Indexes: array of Integer): ITableHint; overload; static;
    /// <summary>Builds the SQL Server ForceSeek table hint.</summary>
    /// <param name="IndexId">Numeric index identifier.</param>
    /// <param name="Columns">Ordered leading index key names.</param>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function ForceSeek(IndexId: Integer; const Columns: array of string): ITableHint; overload; static;
    /// <summary>Builds the SQL Server SpatialWindowMaxCells table hint.</summary>
    /// <param name="Cells">Cell limit from 1 through 8192.</param>
    /// <returns>A hint for TSqlServerTable.Create.</returns>
    class function SpatialWindowMaxCells(Cells: Integer): ITableHint; static;
  end;

  /// <summary>SQL Server table sources for FROM, JOIN and write targets.</summary>
  TSqlServerTable = record
    /// <summary>Creates a VECTOR_SEARCH source with FORCE_ANN_ONLY. Set Limit on the query.</summary>
    /// <param name="Table">Qualified table with optional AS alias.</param>
    /// <param name="Column">Indexed vector column.</param>
    /// <param name="Variable">Existing SQL vector variable including the leading @.</param>
    /// <param name="Metric">cosine, dot or euclidean.</param>
    /// <param name="Alias">Alias for the distance result.</param>
    /// <returns>A SQL Server vector source ordered by distance.</returns>
    class function VectorSearch(const Table, Column, Variable, Metric, Alias: string): TTableReference; static;
    /// <summary>Associates ordered table hints with a single identifier.</summary>
    /// <param name="Table">Qualified table name with optional AS alias.</param>
    /// <param name="Hints">Hints for this reference only.</param>
    /// <returns>A reusable table reference.</returns>
    class function Create(const Table: string; const Hints: array of ITableHint): TTableReference; static;
    /// <summary>Builds an OPENROWSET bulk source using a server-side format file.</summary>
    /// <param name="Path">Data file accessible to SQL Server.</param>
    /// <param name="FormatFile">Server-side format file.</param>
    /// <param name="Alias">Unquoted rowset alias.</param>
    /// <returns>A read-only source for INSERT SELECT.</returns>
    class function Bulk(const Path, FormatFile, Alias: string): TTableReference; static;
  end;

  /// <summary>
  /// Microsoft SQL Server SQL syntax compiler. Inherited Create returns a reference-counted ICompiler for
  /// this dialect. Compilation does not select a provider, connect, or execute SQL; server and driver
  /// capabilities still apply.
  /// </summary>
  TSqlServerCompiler = class(TCompiler)
  protected
    function Table(Context: TCompileContext; Clause: TClause): string; override;
    function TableWithOptions(Clause: TClause; Target: IQuery): string; override;

    constructor CreateInstance; override;
    function CompileLimit(Context: TCompileContext; Query: IQuery)
      : string; override;
    function CompileSelect(Context: TCompileContext; Query: IQuery)
      : string; override;
    function SelectPrefix(Context: TCompileContext; Query: IQuery)
      : string; override;
    function CompileAdHocTable(Context: TCompileContext; Clause: TClause)
      : string; override;
    function DatePart(const Column, Part: string): string; override;
  public
    /// <summary>Produces the dialect Boolean true literal.</summary>
    /// <returns>SQL text representing true.</returns>
    function CompileTrue: string; override;
    /// <summary>Produces the dialect Boolean false literal.</summary>
    /// <returns>SQL text representing false.</returns>
    function CompileFalse: string; override;
    /// <summary>Produces the dialect random-order SQL expression.</summary>
    /// <param name="Seed">Ignored by this compiler.</param>
    /// <returns>NEWID() SQL.</returns>
    function CompileRandom(const Seed: TValue): string; override;
  end;

implementation

uses System.StrUtils;

type
  ISqlServerOptions = interface(ITableOptions)
    ['{AAC52728-533D-4280-97BF-9744F1D4939A}']
    function Render(const Name: string): string;
    function IsBulkSource: Boolean;
    procedure Validate(const Operation: string; BulkInsert: Boolean);
  end;

  TVectorSource = class(TInterfacedObject, ITableOptions)
  private
    FColumn, FVariable, FMetric, FAlias: string;
  public
    function IsNamedTable: Boolean;
    function GetHints: TArray<ITableHint>;
  end;

  THintValue = record
    Keyword, Arguments: string;
  end;

  TSqlServerOptions = class(TInterfacedObject, ISqlServerOptions)
  private
    FHints: TArray<THintValue>;
    FPath, FFormatFile: string;
  public
    function Render(const Name: string): string;
    function IsNamedTable: Boolean;
    function GetHints: TArray<ITableHint>;
    function IsBulkSource: Boolean;
    procedure Validate(const Operation: string; BulkInsert: Boolean);
  end;

function IndexList(const Names: array of string): string; overload;
var
  Name: string;
begin
  if Length(Names) = 0 then
    raise EQueryException.Create('Missing index or column');
  Result := '';
  for Name in Names do
  begin
    if Name.Trim.IsEmpty then
      raise EQueryException.Create('Empty index or column name');
    if Result <> '' then
      Result := Result + ', ';
    Result := Result + '[' + Name.Replace(']', ']]') + ']';
  end;
end;

function IndexList(const Ids: array of Integer): string; overload;
var
  Id: Integer;
begin
  if Length(Ids) = 0 then
    raise EQueryException.Create('Missing index ID');
  Result := '';
  for Id in Ids do
  begin
    if Id < 0 then
      raise EQueryException.Create('Negative index ID');
    if Result <> '' then
      Result := Result + ', ';
    Result := Result + IntToStr(Id);
  end;
end;

class function TSqlServerHint.Token(const Keyword, Arguments: string): ITableHint;
begin
  Result := TSqlServerHint.Create;
  (Result as TSqlServerHint).FKeyword := Keyword;
  (Result as TSqlServerHint).FArguments := Arguments;
end;

class function TSqlServerHint.NoExpand: ITableHint;
begin
  Result := Token('NOEXPAND');
end;

class function TSqlServerHint.ForceScan: ITableHint;
begin
  Result := Token('FORCESCAN');
end;

class function TSqlServerHint.ForceSeek: ITableHint;
begin
  Result := Token('FORCESEEK');
end;

class function TSqlServerHint.HoldLock: ITableHint;
begin
  Result := Token('HOLDLOCK');
end;

class function TSqlServerHint.NoLock: ITableHint;
begin
  Result := Token('NOLOCK');
end;

class function TSqlServerHint.NoWait: ITableHint;
begin
  Result := Token('NOWAIT');
end;

class function TSqlServerHint.PagLock: ITableHint;
begin
  Result := Token('PAGLOCK');
end;

class function TSqlServerHint.ReadCommitted: ITableHint;
begin
  Result := Token('READCOMMITTED');
end;

class function TSqlServerHint.ReadCommittedLock: ITableHint;
begin
  Result := Token('READCOMMITTEDLOCK');
end;

class function TSqlServerHint.ReadPast: ITableHint;
begin
  Result := Token('READPAST');
end;

class function TSqlServerHint.ReadUncommitted: ITableHint;
begin
  Result := Token('READUNCOMMITTED');
end;

class function TSqlServerHint.RepeatableRead: ITableHint;
begin
  Result := Token('REPEATABLEREAD');
end;

class function TSqlServerHint.RowLock: ITableHint;
begin
  Result := Token('ROWLOCK');
end;

class function TSqlServerHint.Serializable: ITableHint;
begin
  Result := Token('SERIALIZABLE');
end;

class function TSqlServerHint.Snapshot: ITableHint;
begin
  Result := Token('SNAPSHOT');
end;

class function TSqlServerHint.TabLock: ITableHint;
begin
  Result := Token('TABLOCK');
end;

class function TSqlServerHint.TabLockX: ITableHint;
begin
  Result := Token('TABLOCKX');
end;

class function TSqlServerHint.UpdLock: ITableHint;
begin
  Result := Token('UPDLOCK');
end;

class function TSqlServerHint.XLock: ITableHint;
begin
  Result := Token('XLOCK');
end;

class function TSqlServerHint.KeepIdentity: ITableHint;
begin
  Result := Token('KEEPIDENTITY');
end;

class function TSqlServerHint.KeepDefaults: ITableHint;
begin
  Result := Token('KEEPDEFAULTS');
end;

class function TSqlServerHint.IgnoreConstraints: ITableHint;
begin
  Result := Token('IGNORE_CONSTRAINTS');
end;

class function TSqlServerHint.IgnoreTriggers: ITableHint;
begin
  Result := Token('IGNORE_TRIGGERS');
end;

class function TSqlServerHint.Index(const IndexName: string): ITableHint;
begin
  Result := Index([IndexName]);
end;

class function TSqlServerHint.Index(const Indexes: array of string): ITableHint;
begin
  Result := Token('INDEX', ' (' + IndexList(Indexes) + ')');
end;

class function TSqlServerHint.ForceSeek(const IndexName: string; const Columns: array of string): ITableHint;
begin
  Result := Token('FORCESEEK', ' (' + IndexList([IndexName]) + ' (' +
    IndexList(Columns) + '))');
end;

class function TSqlServerHint.Index(IndexId: Integer): ITableHint;
begin
  Result := Index([IndexId]);
end;

class function TSqlServerHint.Index(const Indexes: array of Integer): ITableHint;
begin
  Result := Token('INDEX', ' (' + IndexList(Indexes) + ')');
end;

class function TSqlServerHint.ForceSeek(IndexId: Integer; const Columns: array of string): ITableHint;
begin
  if IndexId = 0 then
    raise EQueryException.Create('FORCESEEK cannot use heap index ID 0');
  Result := Token('FORCESEEK', ' (' + IndexList([IndexId]) + ' (' +
    IndexList(Columns) + '))');
end;

class function TSqlServerHint.SpatialWindowMaxCells(Cells: Integer): ITableHint;
begin
  if (Cells < 1) or (Cells > 8192) then
    raise EQueryException.Create('Expected 1..8192 spatial cells');
  Result := Token('SPATIAL_WINDOW_MAX_CELLS', ' = ' + IntToStr(Cells));
end;

class function TSqlServerTable.Create(const Table: string;
  const Hints: array of ITableHint): TTableReference;
begin
  Result := TTableReference.Named(Table).WithHints(Hints);
end;

function TSqlServerHint.EngineCode: string;
begin
  Result := TSqlDialect.MSSql.EngineCode;
end;

function TSqlServerHint.OptionsFor(const Hints: array of ITableHint): ITableOptions;
var
  Options: TSqlServerOptions;
  I: Integer;
begin
  Options := TSqlServerOptions.Create;
  Result := Options as ISqlServerOptions;
  SetLength(Options.FHints, Length(Hints));
  for I := 0 to High(Hints) do
  begin
    if not (Hints[I] is TSqlServerHint) then
      raise EQueryException.Create('Expected SQL Server table hints');
    Options.FHints[I].Keyword := (Hints[I] as TSqlServerHint).FKeyword;
    Options.FHints[I].Arguments := (Hints[I] as TSqlServerHint).FArguments;
  end;
end;

function TVectorSource.IsNamedTable: Boolean;
begin
  Result := False;
end;

function TVectorSource.GetHints: TArray<ITableHint>;
begin
  Result := nil;
end;

class function TSqlServerTable.VectorSearch(const Table, Column, Variable, Metric,
  Alias: string): TTableReference;
var
  Options: TVectorSource;
  I: Integer;
begin
  if Table.Trim.IsEmpty or Column.Trim.IsEmpty or Alias.Trim.IsEmpty or
    (Column = '*') or (Alias = '*') or not MatchText(Metric, ['cosine', 'dot', 'euclidean']) then
    raise EQueryException.Create('Invalid VECTOR_SEARCH source or metric');
  if (Length(Variable) < 2) or (Variable[1] <> '@') then
    raise EQueryException.Create('Expected a vector variable such as @qv');
  for I := 2 to Length(Variable) do
    if not CharInSet(Variable[I], ['A'..'Z', 'a'..'z', '0'..'9', '_']) then
      raise EQueryException.Create('Invalid vector variable');
  Result := TTableReference.Named(Table);
  Options := TVectorSource.Create;
  Result.Options := Options;
  Options.FColumn := Column;
  Options.FVariable := Variable;
  Options.FMetric := LowerCase(Metric);
  Options.FAlias := Alias;
end;

class function TSqlServerTable.Bulk(const Path, FormatFile, Alias: string): TTableReference;
var
  Options: TSqlServerOptions;
begin
  if Path.Trim.IsEmpty or FormatFile.Trim.IsEmpty or Alias.Trim.IsEmpty or (Alias = '*') then
    raise EQueryException.Create('Bulk source requires a path, format file and alias');
  Result := TTableReference.Named(Alias);
  Options := TSqlServerOptions.Create;
  Result.Options := Options as ISqlServerOptions;
  Options.FPath := Path;
  Options.FFormatFile := FormatFile;
end;

function TSqlServerOptions.GetHints: TArray<ITableHint>;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, Length(FHints));
  for I := 0 to High(FHints) do
    Result[I] := TSqlServerHint.Token(FHints[I].Keyword, FHints[I].Arguments);
end;

function TSqlServerOptions.IsNamedTable: Boolean;
begin
  Result := not IsBulkSource;
end;

function TSqlServerOptions.IsBulkSource: Boolean;
begin
  Result := FPath <> '';
end;

function TSqlServerOptions.Render(const Name: string): string;
var
  Hint: THintValue;
  Items: string;
begin
  if IsBulkSource then
    Exit('OPENROWSET(BULK ' + QuotedStr(FPath) + ', FORMATFILE = ' +
      QuotedStr(FFormatFile) + ') AS ' + Name);
  Items := '';
  for Hint in FHints do
  begin
    if Items <> '' then
      Items := Items + ', ';
    Items := Items + Hint.Keyword + Hint.Arguments;
  end;
  Result := Name + ' WITH (' + Items + ')';
end;

procedure TSqlServerOptions.Validate(const Operation: string; BulkInsert: Boolean);
var
  I, J: Integer;
  Key, Access, Isolation, Granularity: string;
  HasIndex, HasSeekKeys: Boolean;

  procedure Claim(var Group: string);
  begin
    if Group <> '' then
      raise EQueryException.CreateFmt('Conflicting hints %s and %s', [Group, Key]);
    Group := Key;
  end;

begin
  if IsBulkSource and (Operation <> 'select') then
    raise EQueryException.Create('OPENROWSET source is read-only');
  HasIndex := False;
  HasSeekKeys := False;
  for I := 0 to High(FHints) do
  begin
    Key := FHints[I].Keyword;
    if Key = '' then
      raise EQueryException.Create('Uninitialized SQL Server table hint');
    for J := 0 to I - 1 do
      if FHints[J].Keyword = Key then
        raise EQueryException.Create('Duplicate table hint ' + Key);
    if MatchStr(Key, ['NOLOCK', 'PAGLOCK', 'READCOMMITTEDLOCK', 'ROWLOCK',
      'TABLOCK', 'TABLOCKX']) then
      Claim(Granularity);
    if MatchStr(Key, ['HOLDLOCK', 'NOLOCK', 'READCOMMITTED', 'REPEATABLEREAD',
      'SERIALIZABLE', 'READUNCOMMITTED', 'SNAPSHOT']) then
      Claim(Isolation);
    if MatchStr(Key, ['FORCESEEK', 'FORCESCAN']) then
      Claim(Access);
    if Key = 'INDEX' then
      HasIndex := True;
    if Key = 'FORCESEEK' then
      HasSeekKeys := FHints[I].Arguments <> '';
    if not BulkInsert and MatchStr(Key, ['KEEPIDENTITY', 'KEEPDEFAULTS',
      'IGNORE_CONSTRAINTS', 'IGNORE_TRIGGERS']) then
      raise EQueryException.Create(Key + ' requires INSERT SELECT FROM OPENROWSET(BULK)');
    if (Operation <> 'select') and MatchStr(Key, ['NOLOCK', 'READUNCOMMITTED',
      'INDEX', 'FORCESEEK', 'FORCESCAN', 'NOEXPAND',
      'SPATIAL_WINDOW_MAX_CELLS']) then
      raise EQueryException.Create(Key + ' is invalid on a write target');
    if (Operation = 'insert') and MatchStr(Key, ['READPAST', 'READCOMMITTEDLOCK']) then
      raise EQueryException.Create(Key + ' is invalid on an INSERT target');
  end;
  if HasIndex and HasSeekKeys then
    raise EQueryException.Create('Parameterized FORCESEEK cannot use INDEX');
end;

function TSqlServerCompiler.Table(Context: TCompileContext; Clause: TClause): string;
var
  V: TVectorSource;
  Source: TClause;
begin
  if (Clause = nil) or not (Clause.TableOptions is TVectorSource) then
    Exit(inherited Table(Context, Clause));
  Source := Context.Queries.Last.GetOne('from', EngineCode);
  if (Source = nil) or (Source.TableOptions <> Clause.TableOptions) then
    raise EQueryException.Create('VECTOR_SEARCH requires a primary FROM source');
  V := Clause.TableOptions as TVectorSource;
  Result := 'VECTOR_SEARCH(TABLE = ' + Wrap(Clause.Name) + ', COLUMN = ' +
    WrapValue(V.FColumn) + ', SIMILAR_TO = ' + V.FVariable + ', METRIC = ' +
    QuotedStr(V.FMetric) + ') AS ' + WrapValue(V.FAlias) + ' WITH (FORCE_ANN_ONLY)';
end;

function TSqlServerCompiler.TableWithOptions(Clause: TClause; Target: IQuery): string;
var
  Options, SourceOptions: ISqlServerOptions;
  Source, InsertClause: TClause;
  Operation: string;
  BulkInsert: Boolean;
begin
  if not Supports(Clause.TableOptions, ISqlServerOptions, Options) then
    Exit(inherited TableWithOptions(Clause, Target));
  Operation := 'select';
  BulkInsert := False;
  if Target <> nil then
  begin
    Operation := Target.Method;
    if Operation = 'insert' then
    begin
      InsertClause := Target.GetOne('insert', EngineCode);
      if (InsertClause <> nil) and (InsertClause.Kind = ckQuery) then
      begin
        Source := InsertClause.Query.GetOne('from', EngineCode);
        BulkInsert := (Source <> nil) and
          Supports(Source.TableOptions, ISqlServerOptions, SourceOptions) and
          SourceOptions.IsBulkSource;
      end;
    end;
  end;
  Options.Validate(Operation, BulkInsert);
  if Options.IsBulkSource then
    Result := Options.Render(WrapValue(Clause.Name))
  else
    Result := Options.Render(Wrap(Clause.Name));
end;

constructor TSqlServerCompiler.CreateInstance;
begin
  inherited;
  FEngineCode := TSqlDialect.MSSql.EngineCode;
  FOpening := '[';
  FClosing := ']';
  FLastId := 'SELECT scope_identity() as Id';
end;

function TSqlServerCompiler.CompileLimit(Context: TCompileContext;
  Query: IQuery): string;
begin
  if UseLegacyPagination then
    Exit('');
  Result := CompileOffsetFetch(Context, Query, 'ORDER BY (SELECT 0)');
end;

function TSqlServerCompiler.CompileSelect(Context: TCompileContext;
  Query: IQuery): string;
var
  L, I, N: Integer;
  O: Int64;
  Q: IQuery;
  Order: string;
  Values: TValues;
  Source: TClause;
  V: TVectorSource;
begin
  Source := Query.GetOne('from', EngineCode);
  if (Source <> nil) and (Source.TableOptions is TVectorSource) then
  begin
    V := Source.TableOptions as TVectorSource;
    L := Query.GetLimit(EngineCode);
    if (L <= 0) or (Query.GetOffset(EngineCode) <> 0) or Query.IsDistinct or
      Query.HasComponent('order', EngineCode) or Query.HasComponent('combine', EngineCode) or
      Query.HasComponent('aggregate', EngineCode) or Query.HasComponent('group', EngineCode) then
      raise EQueryException.Create('VECTOR_SEARCH requires Limit and supplies its own distance order');
    Q := Query.Clone;
    Q.ClearComponent('limit');
    Result := inherited CompileSelect(Context, Q);
    Insert(' TOP (' + IntToStr(L) + ') WITH APPROXIMATE', Result, Length('SELECT') + 1);
    Exit(Result + ' ORDER BY ' + WrapValue(V.FAlias) + '.[distance]');
  end;
  L := Query.GetLimit(EngineCode);
  O := Query.GetOffset(EngineCode);
  if not UseLegacyPagination or (O = 0) then
    Exit(inherited CompileSelect(Context, Query));
  Q := Query.Clone;
  if not Q.HasComponent('select', EngineCode) then
    Q.Select('*');
  N := Context.Bindings.Count;
  Order := CompileOrders(Context, Q);
  if Order = '' then
    Order := 'ORDER BY (SELECT 0)';
  SetLength(Values, Context.Bindings.Count - N);
  for I := 0 to High(Values) do
    Values[I] := Context.Bindings[N + I];
  while Context.Bindings.Count > N do
    Context.Bindings.Delete(Context.Bindings.Count - 1);
  Q.SelectRaw('ROW_NUMBER() OVER (' + Order + ') AS [row_num]', Values);
  Q.ClearComponent('order').ClearComponent('limit').ClearComponent('offset');
  Result := 'SELECT * FROM (' + CompileSelectCore(Context, Q) +
    ') AS [results_wrapper] WHERE [row_num] ';
  if L = 0 then
    Result := Result + '>= ' + Parameter(Context, O + 1)
  else
    Result := Result + 'BETWEEN ' + Parameter(Context, O + 1) + ' AND ' +
      Parameter(Context, O + L);
end;

function TSqlServerCompiler.SelectPrefix(Context: TCompileContext;
  Query: IQuery): string;
var
  L: Integer;
  O: Int64;
  D: string;
begin
  L := Query.GetLimit(EngineCode);
  O := Query.GetOffset(EngineCode);
  if UseLegacyPagination and (L > 0) and (O = 0) and
    (Query.GetOne('aggregate', EngineCode) = nil) then
  begin
    D := '';
    if Query.IsDistinct then
      D := 'DISTINCT ';
    Exit('SELECT ' + D + 'TOP (' + Parameter(Context, L) + ') ');
  end;
  Result := inherited SelectPrefix(Context, Query);
end;

function TSqlServerCompiler.CompileAdHocTable(Context: TCompileContext;
  Clause: TClause): string;
var
  I, J: Integer;
begin
  Result := 'SELECT ' + WrapList(Clause.Columns) + ' FROM (VALUES ';
  for I := 0 to Length(Clause.Values) div Length(Clause.Columns) - 1 do
  begin
    if I > 0 then
      Result := Result + ', ';
    Result := Result + '(';
    for J := 0 to High(Clause.Columns) do
    begin
      if J > 0 then
        Result := Result + ', ';
      Result := Result + Parameter(Context,
        Clause.Values[I * Length(Clause.Columns) + J]);
    end;
    Result := Result + ')';
  end;
  Result := Result + ') AS tbl (' + WrapList(Clause.Columns) + ')';
end;

function TSqlServerCompiler.CompileTrue: string;
begin
  Result := 'cast(1 as bit)';
end;

function TSqlServerCompiler.CompileFalse: string;
begin
  Result := 'cast(0 as bit)';
end;

function TSqlServerCompiler.CompileRandom(const Seed: TValue): string;
begin
  Result := 'NEWID()';
end;

function TSqlServerCompiler.DatePart(const Column, Part: string): string;
begin
  if MatchStr(Part, ['date', 'time']) then
    Result := 'CAST(' + Column + ' AS ' + UpperCase(Part) + ')'
  else
    Result := 'DATEPART(' + UpperCase(Part) + ', ' + Column + ')';
end;

end.
