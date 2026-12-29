unit CompilerClasses.Tests;

interface

uses
  DUnitX.TestFramework;

type

  [TestFixture]
  TCompilerClassTests = class
  public
    [TestCase('SQL Server', 'sqlsrv')]
    [TestCase('PostgreSQL', 'postgres')]
    [TestCase('MySQL', 'mysql')]
    [TestCase('SQLite', 'sqlite')]
    [TestCase('Oracle', 'oracle')]
    [TestCase('Firebird', 'firebird')]
    procedure FactoryCreatesRequestedClass(const Engine: string);
    [Test]
    procedure FactoryDefaultsToSqlServer;
    [Test]
    procedure SqlServerTableHints;
    [Test]
    procedure TableHintScope;
    [Test]
    procedure TableHintWrites;
    [Test]
    procedure InvalidTableHints;
    [Test]
    procedure FluentTableHints;
    [Test]
    procedure ScopedTableHints;
    [Test]
    procedure NestedTableHints;
    [Test]
    procedure RejectNonTableHints;
    [Test]
    procedure MySqlIndexHints;
    [Test]
    procedure SqliteIndexHints;
    [Test]
    procedure PortableIndexHints;
    [Test]
    procedure InvalidIndexHints;
    [Test]
    procedure PostgresRowLocks;
    [Test]
    procedure OracleOptimizerHints;
    [Test]
    procedure FirebirdPlansAndLocks;
    [Test]
    procedure ScopedStatementDirectives;
    [Test]
    procedure InvalidStatementDirectives;
    [Test]
    procedure FactoryRejectsUnsupportedDialect;
    [Test]
    procedure CustomMySqlCompilerInheritsDialectBehavior;
    [Test]
    procedure CustomSqlServerCompilerInheritsLegacyPagination;
  end;

implementation

uses
  System.SysUtils, System.Rtti, QueryBuilder4Delphi.Query.Core,
  QueryBuilder4Delphi.Query,
  QueryBuilder4Delphi.Compilers.Compiler,
  QueryBuilder4Delphi.Compilers.Factory,
  QueryBuilder4Delphi.Compilers.SqlServerCompiler,
  QueryBuilder4Delphi.Compilers.PostgresCompiler,
  QueryBuilder4Delphi.Compilers.MySqlCompiler,
  QueryBuilder4Delphi.Compilers.SqliteCompiler,
  QueryBuilder4Delphi.Compilers.OracleCompiler,
  QueryBuilder4Delphi.Compilers.FirebirdCompiler;

type
  TCompilerClass = class of TCompiler;

  TCustomMySqlCompiler = class(TMySqlCompiler)
  protected
    constructor CreateInstance; override;
  public
    function CompileRandom(const Seed: TValue): string; override;
  end;

  TCustomSqlServerCompiler = class(TSqlServerCompiler)
  protected
    constructor CreateInstance; override;
  end;

constructor TCustomMySqlCompiler.CreateInstance;
begin
  inherited;
  FEngineCode := 'custom_mysql';
end;

function TCustomMySqlCompiler.CompileRandom(const Seed: TValue): string;
begin
  Result := 'CUSTOM_RANDOM()';
end;

constructor TCustomSqlServerCompiler.CreateInstance;
begin
  inherited;
  FEngineCode := 'custom_sqlsrv';
end;

procedure TCompilerClassTests.FactoryCreatesRequestedClass
  (const Engine: string);
var
  CompilerClass: TCompilerClass;
  Compiler: ICompiler;
  Dialect: TSqlDialect;
begin
  if Engine = 'sqlsrv' then
    CompilerClass := TSqlServerCompiler
  else if Engine = 'postgres' then
    CompilerClass := TPostgresCompiler
  else if Engine = 'mysql' then
    CompilerClass := TMySqlCompiler
  else if Engine = 'sqlite' then
    CompilerClass := TSqliteCompiler
  else if Engine = 'oracle' then
    CompilerClass := TOracleCompiler
  else if Engine = 'firebird' then
    CompilerClass := TFirebirdCompiler
  else
    raise EArgumentException.Create('Unknown test engine');

  for Dialect := Low(TSqlDialect) to High(TSqlDialect) do
    if Dialect.EngineCode = Engine then
      Compiler := TQueryCompilerFactory.CreateCompiler(Dialect);
  Assert.IsNotNull(Compiler);
  Assert.IsTrue((Compiler as TCompiler).ClassType = CompilerClass);
  Assert.AreEqual(Engine, Compiler.EngineCode);
end;

procedure TCompilerClassTests.FactoryDefaultsToSqlServer;
var
  Compiler: ICompiler;
begin
  Compiler := TQueryCompilerFactory.CreateCompiler;
  Assert.IsTrue((Compiler as TCompiler).ClassType = TSqlServerCompiler);
  Assert.AreEqual('sqlsrv', Compiler.EngineCode);
end;

procedure TCompilerClassTests.FactoryRejectsUnsupportedDialect;
var
  DialectOrdinal: Integer;
begin
  DialectOrdinal := 255;
  Assert.WillRaise(
    procedure
    begin
      TQueryCompilerFactory.CreateCompiler(TSqlDialect(DialectOrdinal));
    end, EQueryException);
end;

procedure TCompilerClassTests.CustomMySqlCompilerInheritsDialectBehavior;
var
  Compiler: ICompiler;
  Compiled: ISqlResult;
begin
  Compiler := TCustomMySqlCompiler.Create;
  Compiled := Compiler.Compile(TQuery.Create('Books').WhereDate('PublishedAt',
    '2026-10-20').OrderByRandom.Offset(2));
  Assert.AreEqual('SELECT * FROM `Books` WHERE DATE(`PublishedAt`) = @p0 ' +
    'ORDER BY CUSTOM_RANDOM() LIMIT 18446744073709551615 OFFSET @p1',
    Compiled.Sql);
  Assert.AreEqual('2026-10-20', Compiled.Bindings[0].AsString);
  Assert.AreEqual<Int64>(2, Compiled.Bindings[1].AsInt64);

  Compiled := Compiler.Compile(TQuery.Create('Books').Join('Authors',
    'Authors.Id', 'Books.AuthorId').AsUpdate(['Title'], ['Revised']));
  Assert.IsTrue(Compiled.Sql.StartsWith('UPDATE `Books` ' + #10 +
    'INNER JOIN `Authors`'));
  Assert.IsTrue(Compiled.Sql.EndsWith(' SET `Title` = @p0'));

  Compiled := Compiler.Compile(TQuery.Create('Books').&For('custom_mysql',
    function(Q: IQuery): IQuery
    begin
      Result := Q.Where('TenantId', 7);
    end));
  Assert.AreEqual('SELECT * FROM `Books` WHERE `TenantId` = @p0', Compiled.Sql);
  Assert.AreEqual(7, Compiled.Bindings[0].AsInteger);
end;

procedure TCompilerClassTests.CustomSqlServerCompilerInheritsLegacyPagination;
var
  Compiler: ICompiler;
  Compiled: ISqlResult;
begin
  Compiler := TCustomSqlServerCompiler.Create;
  Compiler.UseLegacyPagination := True;
  Compiled := Compiler.Compile(TQuery.Create('Books').WhereTrue('Published')
    .Limit(3));
  Assert.AreEqual
    ('SELECT TOP (@p0) * FROM [Books] WHERE [Published] = cast(1 as bit)',
    Compiled.Sql);
  Assert.AreEqual(3, Compiled.Bindings[0].AsInteger);
  Assert.IsTrue((Compiler as TCompiler).InheritsFrom(TSqlServerCompiler));
end;

procedure TCompilerClassTests.SqlServerTableHints;
  procedure Check(const Hint: ITableHint; const Expected: string);
  begin
    Assert.AreEqual('SELECT * FROM [table1] WITH (' + Expected + ')',
      TQuery.Create.&From(TSqlServerTable.Create('table1', [Hint])).Compile.Sql);
  end;
begin
  Check(THint.NoExpand, 'NOEXPAND');
  Check(THint.ForceAnnOnly, 'FORCE_ANN_ONLY');
  Check(THint.ForceScan, 'FORCESCAN');
  Check(THint.ForceSeek, 'FORCESEEK');
  Check(THint.HoldLock, 'HOLDLOCK');
  Check(THint.NoLock, 'NOLOCK');
  Check(THint.NoWait, 'NOWAIT');
  Check(THint.PagLock, 'PAGLOCK');
  Check(THint.ReadCommitted, 'READCOMMITTED');
  Check(THint.ReadCommittedLock, 'READCOMMITTEDLOCK');
  Check(THint.ReadPast, 'READPAST');
  Check(THint.ReadUncommitted, 'READUNCOMMITTED');
  Check(THint.RepeatableRead, 'REPEATABLEREAD');
  Check(THint.RowLock, 'ROWLOCK');
  Check(THint.Serializable, 'SERIALIZABLE');
  Check(THint.Snapshot, 'SNAPSHOT');
  Check(THint.TabLock, 'TABLOCK');
  Check(THint.TabLockX, 'TABLOCKX');
  Check(THint.UpdLock, 'UPDLOCK');
  Check(THint.XLock, 'XLOCK');
  Check(THint.Index(['IX]1', 'IX2']), 'INDEX ([IX]]1], [IX2])');
  Check(THint.Index([0, 1]), 'INDEX (0, 1)');
  Check(THint.ForceSeek('IX', ['A', 'B']), 'FORCESEEK ([IX] ([A], [B]))');
  Check(THint.ForceSeek(1, ['A']), 'FORCESEEK (1 ([A]))');
  Check(THint.SpatialWindowMaxCells(8192), 'SPATIAL_WINDOW_MAX_CELLS = 8192');
end;

procedure TCompilerClassTests.TableHintScope;
var
  Q: IQuery;
  R: ISqlResult;
begin
  Q := TQuery.Create.&From(TSqlServerTable.Create('dbo.Users as u',
    [THint.UpdLock, THint.ReadPast])).LeftJoin(TSqlServerTable.Create(
    'dbo.Users as v', [THint.Index('IX')]), 'u.Id', 'v.Parent').Where('u.Id', 7);
  R := Q.Clone.Compile;
  Assert.IsTrue(R.Sql.Contains('[dbo].[Users] AS [u] WITH (UPDLOCK, READPAST)'));
  Assert.IsTrue(R.Sql.Contains('[dbo].[Users] AS [v] WITH (INDEX ([IX])) ON'));
  Assert.AreEqual<NativeInt>(1, R.Bindings.Count);
  Assert.AreEqual(7, R.Bindings[0].AsInteger);
  Assert.WillRaise(
    procedure
    begin
      Q.Compile(TSqlDialect.Sqlite);
    end, EQueryException);
  Assert.IsFalse(Q.Clone.&From('Other').Compile.Sql.Contains('UPDLOCK'));
  Assert.AreEqual(R.Sql, Q.Compile.Sql);
end;

procedure TCompilerClassTests.TableHintWrites;
var
  Source, Target: IQuery;
begin
  Source := TQuery.Create.&From(TSqlServerTable.Bulk('a''b', 'fmt', 'src'));
  Target := TQuery.Create.&From(TSqlServerTable.Create('Books',
    [THint.KeepIdentity, THint.KeepDefaults, THint.IgnoreConstraints,
    THint.IgnoreTriggers]));
  Assert.AreEqual('INSERT INTO [Books] WITH (KEEPIDENTITY, KEEPDEFAULTS, ' +
    'IGNORE_CONSTRAINTS, IGNORE_TRIGGERS) ([Id]) SELECT * FROM ' +
    'OPENROWSET(BULK ''a''''b'', FORMATFILE = ''fmt'') AS [src]',
    Target.AsInsert(['Id'], Source).Compile.Sql);
  Target := TQuery.Create.&From(TSqlServerTable.Create('Books', [THint.TabLock]));
  Assert.AreEqual('UPDATE [Books] WITH (TABLOCK) SET [Id] = @p0',
    Target.AsUpdate(['Id'], [1]).Compile.Sql);
  Assert.AreEqual('DELETE FROM [Books] WITH (TABLOCK)', Target.AsDelete.Compile.Sql);
end;

procedure TCompilerClassTests.InvalidTableHints;
  procedure Reject(Q: IQuery);
  begin
    Assert.WillRaise(
      procedure
      begin
        Q.Compile;
      end, EQueryException);
  end;
begin
  Reject(TQuery.Create.&From(TSqlServerTable.Create('t', [THint.RowLock, THint.TabLock])));
  Reject(TQuery.Create.&From(TSqlServerTable.Create('t', [THint.ForceScan, THint.ForceSeek])));
  Reject(TQuery.Create.&From(TSqlServerTable.Create('t', [THint.NoLock])).AsDelete);
  Reject(TQuery.Create.&From(TSqlServerTable.Create('t', [THint.KeepIdentity]))
    .AsInsert(['Id'], [1]));
  Assert.WillRaise(
    procedure
    begin
      THint.SpatialWindowMaxCells(8193);
    end, EQueryException);
end;

procedure TCompilerClassTests.FluentTableHints;
var
  Q: IQuery;
  Sql: string;
begin
  Q := TQuery.Create('Users').WithNoLock;
  Assert.AreEqual('SELECT * FROM [Users] WITH (NOLOCK)', Q.Compile.Sql);
  Assert.AreEqual('SELECT * FROM [Users]', Q.Clone.WithHints([]).Compile.Sql);
  Assert.WillRaise(
    procedure
    begin
      Q.Compile(TSqlDialect.Sqlite);
    end, EQueryException);
  Q.WithHints([THint.UpdLock, THint.ReadPast])
    .Join(Table('Orders').WithNoLock, 'Users.Id', 'Orders.UserId');
  Sql := Q.Compile.Sql;
  Assert.IsTrue(Sql.Contains('[Users] WITH (UPDLOCK, READPAST)'));
  Assert.IsTrue(Sql.Contains('[Orders] WITH (NOLOCK) ON'));
  Sql := Q.AsUpdate(['Name'], ['Ada']).Compile.Sql;
  Assert.IsTrue(Sql.StartsWith('UPDATE [Users] SET [Name] = @p0 FROM [Users] WITH (UPDLOCK, READPAST)'));
end;

procedure TCompilerClassTests.ScopedTableHints;
var
  Q: IQuery;
begin
  Q := TQuery.Create('Users').ForSqlServer(
    function(Source: IQuery): IQuery
    begin
      Result := Source.WithNoLock;
    end);
  Assert.AreEqual('SELECT * FROM [Users] WITH (NOLOCK)', Q.Compile.Sql);
  Assert.AreEqual('SELECT * FROM "Users"', Q.Compile(TSqlDialect.Sqlite).Sql);
  Assert.AreEqual('SELECT * FROM [Users] WITH (NOLOCK)', Q.Clone.Compile.Sql);
end;

procedure TCompilerClassTests.NestedTableHints;
var
  Source: IQuery;
  Compiler: ICompiler;
begin
  Source := TQuery.Create('Users').WithNoLock;
  Assert.IsTrue(TQuery.Create('u').&With('u', Source).Compile.Sql.Contains(
    'SELECT * FROM [Users] WITH (NOLOCK)'));
  Assert.IsTrue(TQuery.Create.&From(Source, 'u').Compile.Sql.Contains(
    '(SELECT * FROM [Users] WITH (NOLOCK)) AS [u]'));
  Compiler := TSqlServerCompiler.Create;
  Compiler.UseLegacyPagination := True;
  Assert.AreEqual('SELECT TOP (@p0) * FROM [Users] WITH (NOLOCK)',
    Compiler.Compile(Source.Limit(3)).Sql);
end;

procedure TCompilerClassTests.RejectNonTableHints;
  procedure Reject(Q: IQuery);
  begin
    Assert.WillRaise(
      procedure
      begin
        Q.WithNoLock;
      end, EQueryException);
  end;
begin
  Reject(TQuery.Create);
  Reject(TQuery.Create.FromRaw('Users'));
  Reject(TQuery.Create.&From(TQuery.Create('Users'), 'u'));
  Reject(TQuery.Create.&From(TSqlServerTable.Bulk('data', 'format', 'u')));
end;

procedure TCompilerClassTests.MySqlIndexHints;
var
  Q: IQuery;
  R: ISqlResult;
begin
  Q := TQuery.Create('Books as b').WithHints([
    TMySqlHint.UseIndex(['IX`1', 'IX2'], TMySqlIndexScope.ForJoin),
    TMySqlHint.IgnoreIndex('IX3', TMySqlIndexScope.ForOrderBy),
    TMySqlHint.UseIndex([], TMySqlIndexScope.ForGroupBy)]);
  Assert.AreEqual('SELECT * FROM `Books` AS `b` USE INDEX FOR JOIN ' +
    '(`IX``1`, `IX2`) IGNORE INDEX FOR ORDER BY (`IX3`) USE INDEX FOR GROUP BY ()',
    Q.Clone.Compile(TSqlDialect.MySql).Sql);
  Q.ForceIndex('PRIMARY').Join(Table('Authors as a').IgnoreIndex('IX'),
    'b.AuthorId', 'a.Id').Where('b.Id', 7);
  R := Q.Compile(TSqlDialect.MySql);
  Assert.IsTrue(R.Sql.Contains('`Books` AS `b` FORCE INDEX (`PRIMARY`)'));
  Assert.IsTrue(R.Sql.Contains('`Authors` AS `a` IGNORE INDEX (`IX`) ON'));
  Assert.AreEqual<NativeInt>(1, R.Bindings.Count);
  Assert.AreEqual(7, R.Bindings[0].AsInteger);
  Assert.IsTrue(Q.Clone.AsUpdate(['Title'], ['New']).Compile(TSqlDialect.MySql)
    .Sql.StartsWith('UPDATE `Books` AS `b` FORCE INDEX (`PRIMARY`)'));
  Assert.IsTrue(Q.AsDelete.Compile(TSqlDialect.MySql).Sql.StartsWith(
    'DELETE `b` FROM `Books` AS `b` FORCE INDEX (`PRIMARY`)'));
end;

procedure TCompilerClassTests.SqliteIndexHints;
var
  Q: IQuery;
begin
  Q := TQuery.Create('Books as b').IndexedBy('IX"Title');
  Assert.AreEqual('SELECT * FROM "Books" AS "b" INDEXED BY "IX""Title"',
    Q.Compile(TSqlDialect.Sqlite).Sql);
  Assert.IsTrue(Q.LeftJoin(Table('Authors as a').NotIndexed, 'b.AuthorId', 'a.Id')
    .Compile(TSqlDialect.Sqlite).Sql.Contains('"Authors" AS "a" NOT INDEXED ON'));
  Assert.AreEqual('DELETE FROM "Books" NOT INDEXED',
    TQuery.Create('Books').NotIndexed.AsDelete.Compile(TSqlDialect.Sqlite).Sql);
end;

procedure TCompilerClassTests.PortableIndexHints;
var
  Q: IQuery;
begin
  Q := TQuery.Create('Books').ForMySql(
    function(Source: IQuery): IQuery
    begin
      Result := Source.UseIndex('IX');
    end).ForSqlite(
    function(Source: IQuery): IQuery
    begin
      Result := Source.IndexedBy('IX');
    end);
  Assert.AreEqual('SELECT * FROM `Books` USE INDEX (`IX`)', Q.Compile(TSqlDialect.MySql).Sql);
  Assert.AreEqual('SELECT * FROM "Books" INDEXED BY "IX"', Q.Compile(TSqlDialect.Sqlite).Sql);
  Assert.AreEqual('SELECT * FROM [Books]', Q.Compile.Sql);
end;

procedure TCompilerClassTests.InvalidIndexHints;
  procedure Reject(Q: IQuery; Dialect: TSqlDialect);
  begin
    Assert.WillRaise(
      procedure
      begin
        Q.Compile(Dialect);
      end, EQueryException);
  end;
begin
  Reject(TQuery.Create('Books').UseIndex('ix'), TSqlDialect.Sqlite);
  Reject(TQuery.Create('Books').NotIndexed, TSqlDialect.MySql);
  Reject(TQuery.Create('Books').ForceIndex('ix').AsDelete, TSqlDialect.MySql);
  Reject(TQuery.Create('Books').IndexedBy('ix').AsInsert(['Id'], [1]), TSqlDialect.Sqlite);
  Reject(TQuery.Create('Books').IgnoreIndex('ix').AsInsert(['Id'], [1]), TSqlDialect.MySql);
  Assert.WillRaise(
    procedure
    begin
      TQuery.Create('Books').WithHints([TMySqlHint.UseIndex('ix'), TMySqlHint.ForceIndex('iy')]);
    end, EQueryException);
  Assert.WillRaise(
    procedure
    begin
      TQuery.Create('Books').WithHints([TMySqlHint.UseIndex('ix'), TSqliteHint.NotIndexed]);
    end, EQueryException);
  Assert.WillRaise(
    procedure
    begin
      TQuery.Create('Books').WithHints([TSqliteHint.IndexedBy('ix'), TSqliteHint.NotIndexed]);
    end, EQueryException);
  Assert.WillRaise(
    procedure
    begin
      TMySqlHint.IgnoreIndex([]);
    end, EQueryException);
  Assert.WillRaise(
    procedure
    begin
      TSqliteHint.IndexedBy(' ');
    end, EQueryException);
end;

procedure TCompilerClassTests.PostgresRowLocks;
var
  Q: IQuery;
  R: ISqlResult;
begin
  Q := TQuery.Create('jobs as j').Join('users as u', 'u.id', 'j.owner')
    .ForUpdate(['j']).SkipLocked.ForKeyShare(['u']).NoWait
    .Where('j.state', 'new').OrderBy('j.id').Limit(3).Offset(1);
  R := Q.Clone.Compile(TSqlDialect.PostgreSql);
  Assert.IsTrue(R.Sql.EndsWith('ORDER BY "j"."id" LIMIT @p1 OFFSET @p2' +
    ' FOR UPDATE OF "j" SKIP LOCKED FOR KEY SHARE OF "u" NOWAIT'), R.Sql);
  Assert.AreEqual<NativeInt>(3, R.Bindings.Count);
  Assert.AreEqual('new', R.Bindings[0].AsString);
  Assert.AreEqual(R.Sql, Q.Compile(TSqlDialect.PostgreSql).Sql);
  Assert.AreEqual('SELECT * FROM "jobs" FOR NO KEY UPDATE',
    TQuery.Create('jobs').ForNoKeyUpdate.Compile(TSqlDialect.PostgreSql).Sql);
  Assert.AreEqual('SELECT * FROM "jobs" FOR SHARE OF "a""b", "c"',
    TQuery.Create('jobs').ForShare(['a"b', 'c']).Compile(TSqlDialect.PostgreSql).Sql);
end;

procedure TCompilerClassTests.OracleOptimizerHints;
var
  Q: IQuery;
  R: ISqlResult;
  Compiler: ICompiler;
begin
  Q := TQuery.Create('Books as b').OptimizerHint('FIRST_ROWS(5)')
    .OptimizerHint('INDEX("b" "IX_Title")').Distinct.Where('b.Id', 7);
  R := Q.Compile(TSqlDialect.Oracle);
  Assert.AreEqual('SELECT /*+ FIRST_ROWS(5) INDEX("b" "IX_Title") */ DISTINCT * ' +
    'FROM "Books" "b" WHERE "b"."Id" = :p0', R.Sql);
  Assert.AreEqual<NativeInt>(1, R.Bindings.Count);
  Compiler := TOracleCompiler.Create;
  Compiler.UseLegacyPagination := True;
  Assert.IsTrue(Compiler.Compile(Q.Limit(5)).Sql.StartsWith(
    'SELECT * FROM (SELECT /*+ FIRST_ROWS(5)'));
  Q := TQuery.Create('Books').OptimizerHint('ALL_ROWS');
  Assert.IsTrue(Q.Clone.AsInsert(['Id'], [1]).Compile(TSqlDialect.Oracle).Sql
    .StartsWith('INSERT /*+ ALL_ROWS */ INTO'));
  Assert.IsTrue(Q.Clone.AsUpdate(['Id'], [1]).Compile(TSqlDialect.Oracle).Sql
    .StartsWith('UPDATE /*+ ALL_ROWS */ "Books" SET'));
  Assert.IsTrue(Q.Clone.AsDelete.Compile(TSqlDialect.Oracle).Sql
    .StartsWith('DELETE /*+ ALL_ROWS */ FROM'));
  Assert.AreEqual('SELECT /*+ NO_MERGE */ * FROM (SELECT /*+ ALL_ROWS */ * FROM "Books") "b"',
    TQuery.Create.&From(Q, 'b').OptimizerHint('NO_MERGE').Compile(TSqlDialect.Oracle).Sql);
end;

procedure TCompilerClassTests.FirebirdPlansAndLocks;
var
  Q: IQuery;
  Sql: string;
begin
  Q := TQuery.Create('Jobs as j').Plan(TFirebirdPlan.Ordered('j', 'IX_Id',
    ['IX_State', 'IX_Owner'])).Where('j.State', 1).OrderBy('j.Id')
    .Limit(3).Offset(1).WithLock.SkipLocked;
  Assert.AreEqual('SELECT * FROM "JOBS" AS "J" WHERE "J"."STATE" = @p0' +
    ' PLAN ("J" ORDER "IX_ID" INDEX ("IX_STATE", "IX_OWNER"))' +
    ' ORDER BY "J"."ID" ROWS @p1 TO @p2 WITH LOCK SKIP LOCKED',
    Q.Clone.Compile(TSqlDialect.Firebird).Sql);
  Q := TQuery.Create('Jobs as j').Join('Users as u', 'j.Owner', 'u.Id')
    .Plan(TFirebirdPlan.Join([TFirebirdPlan.Natural('j'), TFirebirdPlan.Index('u', 'ix"id')]));
  Sql := Q.Compile(TSqlDialect.Firebird).Sql;
  Assert.IsTrue(Sql.EndsWith(' PLAN JOIN ("J" NATURAL, "U" INDEX ("IX""ID"))'), Sql);
  Q.Plan(TFirebirdPlan.Merge([TFirebirdPlan.Sort(TFirebirdPlan.Natural('j')),
    TFirebirdPlan.Sort(TFirebirdPlan.Natural('u'))]));
  Assert.IsTrue(Q.Compile(TSqlDialect.Firebird).Sql.EndsWith(
    ' PLAN MERGE (SORT ("J" NATURAL), SORT ("U" NATURAL))'));
  Q.Plan(TFirebirdPlan.Hash([TFirebirdPlan.Natural('j'), TFirebirdPlan.Natural('u')]));
  Assert.IsTrue(Q.Compile(TSqlDialect.Firebird).Sql.EndsWith(
    ' PLAN HASH ("J" NATURAL, "U" NATURAL)'));
  Q := TQuery.Create('Jobs').Plan(TFirebirdPlan.Natural('Jobs')).Where('Id', 1);
  Assert.AreEqual('DELETE FROM "JOBS" WHERE "ID" = @p0 PLAN ("JOBS" NATURAL)',
    Q.Clone.AsDelete.Compile(TSqlDialect.Firebird).Sql);
  Assert.IsTrue(Q.AsUpdate(['Id'], [2]).Compile(TSqlDialect.Firebird).Sql
    .EndsWith('WHERE "ID" = @p1 PLAN ("JOBS" NATURAL)'));
end;

procedure TCompilerClassTests.ScopedStatementDirectives;
var
  Q: IQuery;
begin
  Q := TQuery.Create('Jobs').ForPostgreSql(
    function(Source: IQuery): IQuery
    begin
      Result := Source.ForUpdate.NoWait;
    end).ForOracle(
    function(Source: IQuery): IQuery
    begin
      Result := Source.OptimizerHint('ALL_ROWS');
    end).ForFirebird(
    function(Source: IQuery): IQuery
    begin
      Result := Source.Plan(TFirebirdPlan.Natural('Jobs')).WithLock;
    end);
  Assert.AreEqual('SELECT * FROM "Jobs" FOR UPDATE NOWAIT', Q.Compile(TSqlDialect.PostgreSql).Sql);
  Assert.AreEqual('SELECT /*+ ALL_ROWS */ * FROM "Jobs"', Q.Compile(TSqlDialect.Oracle).Sql);
  Assert.AreEqual('SELECT * FROM "JOBS" PLAN ("JOBS" NATURAL) WITH LOCK',
    Q.Compile(TSqlDialect.Firebird).Sql);
  Assert.AreEqual('SELECT * FROM [Jobs]', Q.Compile.Sql);
  Assert.AreEqual('SELECT * FROM "Jobs"', Q.Compile(TSqlDialect.Sqlite).Sql);
end;

procedure TCompilerClassTests.InvalidStatementDirectives;
  procedure Reject(Q: IQuery; Dialect: TSqlDialect);
  begin
    Assert.WillRaise(
      procedure
      begin
        Q.Compile(Dialect);
      end, EQueryException);
  end;
begin
  Reject(TQuery.Create('t').ForShare, TSqlDialect.Sqlite);
  Reject(TQuery.Create('t').OptimizerHint('ALL_ROWS'), TSqlDialect.PostgreSql);
  Reject(TQuery.Create('t').Plan(TFirebirdPlan.Natural('t')), TSqlDialect.Oracle);
  Reject(TQuery.Create('t').ForUpdate.Distinct, TSqlDialect.PostgreSql);
  Reject(TQuery.Create('t').ForUpdate.SelectCount('*'), TSqlDialect.PostgreSql);
  Reject(TQuery.Create('t').ForUpdate.AsDelete, TSqlDialect.PostgreSql);
  Reject(TQuery.Create('t').Union(TQuery.Create('u').ForShare), TSqlDialect.PostgreSql);
  Reject(TQuery.Create('t').WithLock.Join('u', 't.a', 'u.a'), TSqlDialect.Firebird);
  Reject(TQuery.Create.&From(TQuery.Create('t').WithLock, 'x'), TSqlDialect.Firebird);
  Reject(TQuery.Create('t').Plan(TFirebirdPlan.Natural('t')).AsInsert(['id'], [1]),
    TSqlDialect.Firebird);
  Assert.WillRaise(
    procedure
    begin
      TQuery.Create('t').SkipLocked;
    end, EQueryException);
  Assert.WillRaise(
    procedure
    begin
      TQuery.Create('t').ForUpdate.NoWait.SkipLocked;
    end, EQueryException);
  Assert.WillRaise(
    procedure
    begin
      TQuery.Create('t').OptimizerHint('ALL_ROWS */ SELECT 1');
    end, EQueryException);
  Assert.WillRaise(
    procedure
    begin
      TFirebirdPlan.Join([TFirebirdPlan.Natural('t')]);
    end, EQueryException);
end;

initialization

TDUnitX.RegisterTestFixture(TCompilerClassTests);

end.
