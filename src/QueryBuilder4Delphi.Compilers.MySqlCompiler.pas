unit QueryBuilder4Delphi.Compilers.MySqlCompiler;

interface

uses System.SysUtils, System.Rtti, QueryBuilder4Delphi.Query.Core,
  QueryBuilder4Delphi.Compilers.Compiler;

{$SCOPEDENUMS ON}
type
  /// <summary>Execution phase affected by a MySQL index hint.</summary>
  TMySqlIndexScope = (All, ForJoin, ForOrderBy, ForGroupBy);

  /// <summary>Index directives for MySQL table references.</summary>
  TMySqlHint = record
    /// <summary>Creates a MySQL USE INDEX hint.</summary>
    /// <param name="IndexName">Unquoted index name.</param>
    /// <param name="Scope">Query phase, defaulting to all phases.</param>
    /// <returns>A hint for WithHints.</returns>
    class function UseIndex(const IndexName: string;
      Scope: TMySqlIndexScope = TMySqlIndexScope.All): ITableHint; overload; static;
    /// <summary>Creates a MySQL USE INDEX hint.</summary>
    /// <param name="Indexes">Unquoted names. Only USE INDEX accepts an empty list.</param>
    /// <param name="Scope">Query phase, defaulting to all phases.</param>
    /// <returns>A hint for WithHints.</returns>
    class function UseIndex(const Indexes: array of string;
      Scope: TMySqlIndexScope = TMySqlIndexScope.All): ITableHint; overload; static;
    /// <summary>Creates a MySQL FORCE INDEX hint.</summary>
    /// <param name="IndexName">Unquoted index name.</param>
    /// <param name="Scope">Query phase, defaulting to all phases.</param>
    /// <returns>A hint for WithHints.</returns>
    class function ForceIndex(const IndexName: string;
      Scope: TMySqlIndexScope = TMySqlIndexScope.All): ITableHint; overload; static;
    /// <summary>Creates a MySQL FORCE INDEX hint.</summary>
    /// <param name="Indexes">Unquoted names. Only USE INDEX accepts an empty list.</param>
    /// <param name="Scope">Query phase, defaulting to all phases.</param>
    /// <returns>A hint for WithHints.</returns>
    class function ForceIndex(const Indexes: array of string;
      Scope: TMySqlIndexScope = TMySqlIndexScope.All): ITableHint; overload; static;
    /// <summary>Creates a MySQL IGNORE INDEX hint.</summary>
    /// <param name="IndexName">Unquoted index name.</param>
    /// <param name="Scope">Query phase, defaulting to all phases.</param>
    /// <returns>A hint for WithHints.</returns>
    class function IgnoreIndex(const IndexName: string;
      Scope: TMySqlIndexScope = TMySqlIndexScope.All): ITableHint; overload; static;
    /// <summary>Creates a MySQL IGNORE INDEX hint.</summary>
    /// <param name="Indexes">Unquoted names. Only USE INDEX accepts an empty list.</param>
    /// <param name="Scope">Query phase, defaulting to all phases.</param>
    /// <returns>A hint for WithHints.</returns>
    class function IgnoreIndex(const Indexes: array of string;
      Scope: TMySqlIndexScope = TMySqlIndexScope.All): ITableHint; overload; static;
  end;

  /// <summary>
  /// MySQL SQL syntax compiler. Inherited Create returns a reference-counted ICompiler for this dialect.
  /// Compilation does not select a provider, connect, or execute SQL; server and driver capabilities still
  /// apply.
  /// </summary>
  TMySqlCompiler = class(TCompiler)
  protected
    function TableWithOptions(Clause: TClause; Target: IQuery): string; override;
    constructor CreateInstance; override;
    function CompileLimit(Context: TCompileContext; Query: IQuery)
      : string; override;
    function CompileJoinedUpdate(Context: TCompileContext; Query: IQuery;
      FromClause, UpdateClause: TClause): string; override;
  public
    /// <summary>Produces the dialect random-order SQL expression.</summary>
    /// <param name="Seed">Integer seed for RAND; TValue.Empty omits the argument.</param>
    /// <returns>RAND() or RAND(Seed) SQL.</returns>
    function CompileRandom(const Seed: TValue): string; override;
  end;

implementation

uses System.StrUtils;

type
  TIndexDirective = class(TInterfacedObject, ITableHint)
  private
    FAction: string;
    FNames: TArray<string>;
    FScope: TMySqlIndexScope;
  public
    constructor Create(const Action: string; const Names: array of string;
      Scope: TMySqlIndexScope);
    function EngineCode: string;
    function OptionsFor(const Hints: array of ITableHint): ITableOptions;
  end;

  TIndexOptions = class(TInterfacedObject, ITableOptions)
  private
    FHints: TArray<ITableHint>;
  public
    function IsNamedTable: Boolean;
    function GetHints: TArray<ITableHint>;
  end;

constructor TIndexDirective.Create(const Action: string; const Names: array of string;
  Scope: TMySqlIndexScope);
var
  I: Integer;
begin
  inherited Create;
  if (Length(Names) = 0) and (Action <> 'USE INDEX') then
    raise EQueryException.Create(Action + ' requires at least one index');
  FAction := Action;
  FScope := Scope;
  SetLength(FNames, Length(Names));
  for I := 0 to High(Names) do
  begin
    if Names[I].Trim.IsEmpty or (Names[I] = '*') then
      raise EQueryException.Create('Expected a MySQL index name');
    FNames[I] := Names[I];
  end;
end;

function TIndexDirective.EngineCode: string;
begin
  Result := TSqlDialect.MySql.EngineCode;
end;

function TIndexDirective.OptionsFor(const Hints: array of ITableHint): ITableOptions;
var
  Options: TIndexOptions;
  I: Integer;
  Action, Choice: string;
begin
  Options := TIndexOptions.Create;
  Result := Options;
  SetLength(Options.FHints, Length(Hints));
  for I := 0 to High(Hints) do
  begin
    if not (Hints[I] is TIndexDirective) then
      raise EQueryException.Create('Expected MySQL index hints');
    Action := (Hints[I] as TIndexDirective).FAction;
    if Action <> 'IGNORE INDEX' then
    begin
      if (Choice <> '') and (Choice <> Action) then
        raise EQueryException.Create('Cannot mix USE INDEX and FORCE INDEX');
      Choice := Action;
    end;
    Options.FHints[I] := Hints[I];
  end;
end;

function TIndexOptions.GetHints: TArray<ITableHint>;
begin
  Result := Copy(FHints);
end;

function TIndexOptions.IsNamedTable: Boolean;
begin
  Result := True;
end;

function TMySqlCompiler.TableWithOptions(Clause: TClause; Target: IQuery): string;
const
  Scopes: array[TMySqlIndexScope] of string =
    ('', ' FOR JOIN', ' FOR ORDER BY', ' FOR GROUP BY');
var
  Hint: ITableHint;
  Directive: TIndexDirective;
  I: Integer;
begin
  if not (Clause.TableOptions is TIndexOptions) then
    Exit(inherited TableWithOptions(Clause, Target));
  if (Target <> nil) and ((Target.Method = 'insert') or
    ((Target.Method = 'delete') and not Target.HasComponent('join', EngineCode))) then
    raise EQueryException.Create('MySQL index hints require SELECT, UPDATE or joined DELETE');
  Result := Wrap(Clause.Name);
  for Hint in (Clause.TableOptions as TIndexOptions).FHints do
  begin
    Directive := Hint as TIndexDirective;
    Result := Result + ' ' + Directive.FAction + Scopes[Directive.FScope] + ' (';
    for I := 0 to High(Directive.FNames) do
    begin
      if I > 0 then
        Result := Result + ', ';
      Result := Result + WrapValue(Directive.FNames[I]);
    end;
    Result := Result + ')';
  end;
end;

class function TMySqlHint.UseIndex(const IndexName: string;
  Scope: TMySqlIndexScope): ITableHint;
begin
  Result := UseIndex([IndexName], Scope);
end;

class function TMySqlHint.UseIndex(const Indexes: array of string;
  Scope: TMySqlIndexScope): ITableHint;
begin
  Result := TIndexDirective.Create('USE INDEX', Indexes, Scope);
end;

class function TMySqlHint.ForceIndex(const IndexName: string;
  Scope: TMySqlIndexScope): ITableHint;
begin
  Result := ForceIndex([IndexName], Scope);
end;

class function TMySqlHint.ForceIndex(const Indexes: array of string;
  Scope: TMySqlIndexScope): ITableHint;
begin
  Result := TIndexDirective.Create('FORCE INDEX', Indexes, Scope);
end;

class function TMySqlHint.IgnoreIndex(const IndexName: string;
  Scope: TMySqlIndexScope): ITableHint;
begin
  Result := IgnoreIndex([IndexName], Scope);
end;

class function TMySqlHint.IgnoreIndex(const Indexes: array of string;
  Scope: TMySqlIndexScope): ITableHint;
begin
  Result := TIndexDirective.Create('IGNORE INDEX', Indexes, Scope);
end;

constructor TMySqlCompiler.CreateInstance;
begin
  inherited;
  FEngineCode := TSqlDialect.MySql.EngineCode;
  FOpening := '`';
  FClosing := '`';
  FLastId := 'SELECT last_insert_id() as Id';
end;

function TMySqlCompiler.CompileRandom(const Seed: TValue): string;
begin
  if Seed.IsEmpty then
    Result := 'RAND()'
  else
    Result := 'RAND(' + IntToStr(Seed.AsInteger) + ')';
end;

function TMySqlCompiler.CompileLimit(Context: TCompileContext;
  Query: IQuery): string;
begin
  if (Query.GetLimit(EngineCode) = 0) and (Query.GetOffset(EngineCode) > 0) then
    Exit('LIMIT 18446744073709551615 OFFSET ' + Parameter(Context,
      Query.GetOffset(EngineCode)));
  Result := inherited CompileLimit(Context, Query);
end;

function TMySqlCompiler.CompileJoinedUpdate(Context: TCompileContext;
  Query: IQuery; FromClause, UpdateClause: TClause): string;
var
  TableSql: string;
begin
  TableSql := WriteTable(Context, FromClause, Query) + CompileJoins(Context, Query);
  Result := 'UPDATE ' + TableSql + ' SET ' + CompileUpdateAssignments(Context,
    UpdateClause);
end;

end.
