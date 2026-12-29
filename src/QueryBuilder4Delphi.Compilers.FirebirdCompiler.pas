unit QueryBuilder4Delphi.Compilers.FirebirdCompiler;

interface

uses System.SysUtils, System.Rtti, QueryBuilder4Delphi.Query.Core,
  QueryBuilder4Delphi.Compilers.Compiler;

type
  /// <summary>Builds Firebird PLAN expressions using identifiers and nested plan nodes.</summary>
  TFirebirdPlan = record
    /// <summary>Reads a relation in natural order.</summary>
    /// <param name="Relation">Unquoted table name or alias.</param>
    /// <returns>An immutable plan node.</returns>
    class function Natural(const Relation: string): IFirebirdPlan; static;
    /// <summary>Uses one index.</summary>
    /// <param name="Relation">Unquoted table name or alias.</param>
    /// <param name="IndexName">Unquoted index name.</param>
    /// <returns>An immutable plan node.</returns>
    class function Index(const Relation, IndexName: string): IFirebirdPlan; overload; static;
    /// <summary>Uses the specified indexes.</summary>
    /// <param name="Relation">Unquoted table name or alias.</param>
    /// <param name="Indexes">Unquoted index names.</param>
    /// <returns>An immutable plan node.</returns>
    class function Index(const Relation: string; const Indexes: array of string): IFirebirdPlan; overload; static;
    /// <summary>Traverses an index in order.</summary>
    /// <param name="Relation">Unquoted table name or alias.</param>
    /// <param name="IndexName">Unquoted index name.</param>
    /// <returns>An immutable plan node.</returns>
    class function Ordered(const Relation, IndexName: string): IFirebirdPlan; overload; static;
    /// <summary>Traverses an index with optional filtering indexes.</summary>
    /// <param name="Relation">Unquoted table name or alias.</param>
    /// <param name="IndexName">Unquoted index name.</param>
    /// <param name="Indexes">Unquoted index names.</param>
    /// <returns>An immutable plan node.</returns>
    class function Ordered(const Relation, IndexName: string; const Indexes: array of string): IFirebirdPlan; overload; static;
    /// <summary>Combines plan nodes with JOIN.</summary>
    /// <param name="Inputs">Two or more plan nodes.</param>
    /// <returns>An immutable plan node.</returns>
    class function Join(const Inputs: array of IFirebirdPlan): IFirebirdPlan; static;
    /// <summary>Combines plan nodes with HASH.</summary>
    /// <param name="Inputs">Two or more plan nodes.</param>
    /// <returns>An immutable plan node.</returns>
    class function Hash(const Inputs: array of IFirebirdPlan): IFirebirdPlan; static;
    /// <summary>Combines plan nodes with MERGE.</summary>
    /// <param name="Inputs">Two or more plan nodes.</param>
    /// <returns>An immutable plan node.</returns>
    class function Merge(const Inputs: array of IFirebirdPlan): IFirebirdPlan; static;
    /// <summary>Sorts one plan node.</summary>
    /// <param name="Input">Plan node to sort.</param>
    /// <returns>An immutable plan node.</returns>
    class function Sort(const Input: IFirebirdPlan): IFirebirdPlan; static;
  end;

  /// <summary>
  /// Firebird SQL syntax compiler. Inherited Create returns a reference-counted ICompiler for this dialect.
  /// Compilation does not select a provider, connect, or execute SQL; server and driver capabilities still
  /// apply.
  /// </summary>
  TFirebirdCompiler = class(TCompiler)
  protected
    function CompilePlan(Query: IQuery): string; override;
    function CompileSelect(Context: TCompileContext; Query: IQuery): string; override;
    constructor CreateInstance; override;
    function SelectPrefix(Context: TCompileContext; Query: IQuery)
      : string; override;
    function CompileLimit(Context: TCompileContext; Query: IQuery)
      : string; override;
    function CompileInsertRows(Context: TCompileContext;
      const TableSql, Columns: string; const Inserts: TArray<TClause>)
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
    /// <returns>RAND() SQL.</returns>
    function CompileRandom(const Seed: TValue): string; override;
    /// <summary>Quotes one identifier component and escapes its closing quote characters.</summary>
    /// <param name="Value">Identifier text to quote.</param>
    /// <returns>Quoted identifier text, or an unchanged asterisk.</returns>
    /// <remarks>
    /// Firebird uppercases the entire quoted identifier, including explicitly supplied quote characters;
    /// mixed-case identifier preservation is not provided.
    /// </remarks>
    function WrapValue(const Value: string): string; override;
  end;

implementation

uses System.StrUtils;

type
  TPlanNode = class(TInterfacedObject, IFirebirdPlan)
  private
    FOperation, FRelation, FOrder: string;
    FIndexes: TArray<string>;
    FInputs: TArray<IFirebirdPlan>;
  public
    class function Access(const Relation, OrderIndex: string;
      const Indexes: array of string): IFirebirdPlan; static;
    class function Combine(const Operation: string;
      const Inputs: array of IFirebirdPlan): IFirebirdPlan; static;
    function Render(Compiler: TFirebirdCompiler; Root: Boolean): string;
  end;

procedure RequireName(const Name: string);
begin
  if Name.Trim.IsEmpty or (Name = '*') then
    raise EQueryException.Create('Expected a Firebird plan identifier');
end;

class function TPlanNode.Access(const Relation, OrderIndex: string;
  const Indexes: array of string): IFirebirdPlan;
var
  Node: TPlanNode;
  Name: string;
begin
  RequireName(Relation);
  for Name in Indexes do
    RequireName(Name);
  Node := TPlanNode.Create;
  Result := Node;
  Node.FRelation := Relation;
  Node.FOrder := OrderIndex;
  Node.FIndexes := CopyStrings(Indexes);
end;

class function TPlanNode.Combine(const Operation: string;
  const Inputs: array of IFirebirdPlan): IFirebirdPlan;
var
  Node: TPlanNode;
  I: Integer;
begin
  if (Operation <> 'SORT') and (Length(Inputs) < 2) then
    raise EQueryException.Create(Operation + ' requires at least two inputs');
  Node := TPlanNode.Create;
  Result := Node;
  Node.FOperation := Operation;
  SetLength(Node.FInputs, Length(Inputs));
  for I := 0 to High(Inputs) do
  begin
    if not (Inputs[I] is TPlanNode) then
      raise EQueryException.Create('Expected a Firebird plan node');
    if (Operation = 'MERGE') and ((Inputs[I] as TPlanNode).FOperation <> 'SORT') then
      raise EQueryException.Create('MERGE requires sorted inputs');
    Node.FInputs[I] := Inputs[I];
  end;
end;

function TPlanNode.Render(Compiler: TFirebirdCompiler; Root: Boolean): string;
var
  I: Integer;
begin
  if FOperation <> '' then
  begin
    Result := FOperation + ' (';
    for I := 0 to High(FInputs) do
    begin
      if I > 0 then
        Result := Result + ', ';
      Result := Result + (FInputs[I] as TPlanNode).Render(Compiler, False);
    end;
    Exit(Result + ')');
  end;
  Result := Compiler.WrapValue(FRelation);
  if FOrder <> '' then
    Result := Result + ' ORDER ' + Compiler.WrapValue(FOrder);
  if Length(FIndexes) > 0 then
  begin
    Result := Result + ' INDEX (';
    for I := 0 to High(FIndexes) do
    begin
      if I > 0 then
        Result := Result + ', ';
      Result := Result + Compiler.WrapValue(FIndexes[I]);
    end;
    Result := Result + ')';
  end
  else if FOrder = '' then
    Result := Result + ' NATURAL';
  if Root then
    Result := '(' + Result + ')';
end;

class function TFirebirdPlan.Natural(const Relation: string): IFirebirdPlan;
begin
  Result := TPlanNode.Access(Relation, '', []);
end;

class function TFirebirdPlan.Index(const Relation, IndexName: string): IFirebirdPlan;
begin
  Result := Index(Relation, [IndexName]);
end;

class function TFirebirdPlan.Index(const Relation: string; const Indexes: array of string): IFirebirdPlan;
begin
  if Length(Indexes) = 0 then
    raise EQueryException.Create('INDEX requires at least one index');
  Result := TPlanNode.Access(Relation, '', Indexes);
end;

class function TFirebirdPlan.Ordered(const Relation, IndexName: string): IFirebirdPlan;
begin
  Result := Ordered(Relation, IndexName, []);
end;

class function TFirebirdPlan.Ordered(const Relation, IndexName: string; const Indexes: array of string): IFirebirdPlan;
begin
  RequireName(IndexName);
  Result := TPlanNode.Access(Relation, IndexName, Indexes);
end;

class function TFirebirdPlan.Join(const Inputs: array of IFirebirdPlan): IFirebirdPlan;
begin
  Result := TPlanNode.Combine('JOIN', Inputs);
end;

class function TFirebirdPlan.Hash(const Inputs: array of IFirebirdPlan): IFirebirdPlan;
begin
  Result := TPlanNode.Combine('HASH', Inputs);
end;

class function TFirebirdPlan.Merge(const Inputs: array of IFirebirdPlan): IFirebirdPlan;
begin
  Result := TPlanNode.Combine('MERGE', Inputs);
end;

class function TFirebirdPlan.Sort(const Input: IFirebirdPlan): IFirebirdPlan;
begin
  Result := TPlanNode.Combine('SORT', [Input]);
end;

function TFirebirdCompiler.CompilePlan(Query: IQuery): string;
var
  C, Source: TClause;
  Relation, Alias: string;
  Node: IFirebirdPlan;
begin
  C := Query.GetOne('plan', EngineCode);
  if C = nil then
    Exit('');
  if C.Op = '' then
    Node := C.Value.AsType<IFirebirdPlan>
  else
  begin
    Source := Query.GetOne('from', EngineCode);
    if (Source = nil) or (Source.Kind <> ckIdentifier) or Query.HasComponent('join', EngineCode) then
      raise EQueryException.Create('Use an explicit Firebird plan for multiple tables');
    SplitAlias(Source.Name, Relation, Alias);
    if Alias <> '' then
      Relation := Alias;
    if C.Op = 'NATURAL' then
      Node := TFirebirdPlan.Natural(Relation)
    else if C.Op = 'INDEX' then
      Node := TFirebirdPlan.Index(Relation, C.Name)
    else if C.Op = 'ORDER' then
      Node := TFirebirdPlan.Ordered(Relation, C.Name)
    else
      raise EQueryException.Create('Invalid Firebird plan operation');
  end;
  if not (Node is TPlanNode) then
    raise EQueryException.Create('Invalid Firebird plan');
  Result := ' PLAN ' + (Node as TPlanNode).Render(Self, True);
end;

function TFirebirdCompiler.CompileSelect(Context: TCompileContext; Query: IQuery): string;
var
  Locks: TArray<TClause>;
  Source: TClause;
begin
  Locks := Query.GetComponents('lock', EngineCode);
  if Length(Locks) = 0 then
    Exit(inherited CompileSelect(Context, Query));
  Source := Query.GetOne('from', EngineCode);
  if (Length(Locks) <> 1) or (Context.Queries.Count <> 1) or
    (Source = nil) or (Source.Kind <> ckIdentifier) or Query.HasComponent('join', EngineCode) then
    raise EQueryException.Create('WITH LOCK requires one top-level table');
  Result := inherited CompileSelect(Context, Query) + ' WITH LOCK';
  if Locks[0].Op <> '' then
    Result := Result + ' ' + Locks[0].Op;
end;

constructor TFirebirdCompiler.CreateInstance;
begin
  inherited;
  FEngineCode := TSqlDialect.Firebird.EngineCode;
  FDummyTable := 'RDB$DATABASE';
  FSupportsJoinWrites := False;
end;

function TFirebirdCompiler.CompileTrue: string;
begin
  Result := '1';
end;

function TFirebirdCompiler.CompileFalse: string;
begin
  Result := '0';
end;

function TFirebirdCompiler.CompileRandom(const Seed: TValue): string;
begin
  Result := 'RAND()';
end;

function TFirebirdCompiler.WrapValue(const Value: string): string;
begin
  Result := UpperCase(inherited WrapValue(Value));
end;

function TFirebirdCompiler.SelectPrefix(Context: TCompileContext;
  Query: IQuery): string;
var
  L: Integer;
  O: Int64;
  D: string;
begin
  if Query.GetOne('aggregate', EngineCode) <> nil then
    Exit('SELECT ');
  L := Query.GetLimit(EngineCode);
  O := Query.GetOffset(EngineCode);
  D := '';
  if Query.IsDistinct then
    D := 'DISTINCT ';
  if (L > 0) and (O = 0) then
    Exit('SELECT FIRST ' + Parameter(Context, L) + ' ' + D);
  if (L = 0) and (O > 0) then
    Exit('SELECT SKIP ' + Parameter(Context, O) + ' ' + D);
  Result := inherited SelectPrefix(Context, Query);
end;

function TFirebirdCompiler.CompileLimit(Context: TCompileContext;
  Query: IQuery): string;
var
  L: Integer;
  O: Int64;
begin
  L := Query.GetLimit(EngineCode);
  O := Query.GetOffset(EngineCode);
  Result := '';
  if (L > 0) and (O > 0) then
    Result := 'ROWS ' + Parameter(Context, O + 1) + ' TO ' +
      Parameter(Context, O + L);
end;

function TFirebirdCompiler.CompileInsertRows(Context: TCompileContext;
  const TableSql, Columns: string; const Inserts: TArray<TClause>): string;
var
  I: Integer;
begin
  if Length(Inserts) = 1 then
    Exit(inherited CompileInsertRows(Context, TableSql, Columns, Inserts));
  Result := 'INSERT INTO ' + TableSql + Columns + ' ';
  for I := 0 to High(Inserts) do
  begin
    if I > 0 then
      Result := Result + ' UNION ALL ';
    Result := Result + 'SELECT ' + Parameterize(Context, Inserts[I].Values) +
      ' FROM RDB$DATABASE';
  end;
end;

function TFirebirdCompiler.DatePart(const Column, Part: string): string;
begin
  if MatchStr(Part, ['date', 'time']) then
    Result := 'CAST(' + Column + ' as ' + UpperCase(Part) + ')'
  else
    Result := 'EXTRACT(' + UpperCase(Part) + ' FROM ' + Column + ')';
end;

end.
