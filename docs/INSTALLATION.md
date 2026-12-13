# Installation

QueryBuilder4Delphi compiles from source with your application in Delphi 12+
for Windows (Win32 or Win64). The core uses only the Delphi RTL. FireDAC is
optional.

## Choose how to get the source

Use **one** of the following methods. The examples assume `MyApp.dproj` is
in the root of your application repository, `MyApp`.

### Git submodule (recommended)

A submodule lets everyone who clones your application build against the same
library commit. From the root of your application's Git repository, start
with an empty staging area and run:

```sh
git submodule add https://github.com/auchri/QueryBuilder4Delphi.git vendor/QueryBuilder4Delphi
git -C vendor/QueryBuilder4Delphi checkout v2.0.0
git add .gitmodules vendor/QueryBuilder4Delphi
git commit -m "Add QueryBuilder4Delphi v2.0.0"
```

The first command registers the repository in `.gitmodules`. After you check
out the release tag, `git add` records its exact commit in the application's
index. Commit the Delphi project settings after configuring the search path.

### ZIP download

Without Git, download **Source code (zip)** from the
[v2.0.0 release](https://github.com/auchri/QueryBuilder4Delphi/releases/tag/v2.0.0).
Extract the archive into `MyApp/vendor` and rename the extracted folder to
`QueryBuilder4Delphi`. Both the ZIP and submodule layouts should look like this:

```text
MyApp/
  MyApp.dproj
  MyApp.dpr
  vendor/
    QueryBuilder4Delphi/
      src/
        QueryBuilder4Delphi.Query.Core.pas
        QueryBuilder4Delphi.Query.pas
        ...
```

### Separate Git clone

To share one checkout across several local projects, run this from the
**parent** of `MyApp`:

```sh
git clone --branch v2.0.0 https://github.com/auchri/QueryBuilder4Delphi.git QueryBuilder4Delphi
```

Use `..\QueryBuilder4Delphi\src` as the search path for `MyApp.dproj`.
Switching versions in this checkout affects every project that uses it.

## Set the project search path

1. Open your application in Delphi and choose **Project > Options > Building >
   Delphi Compiler**.
2. Set **Target** to **All Configurations - All Platforms** to share the path
   across Debug and Release builds for Win32 and Win64.
3. In **Search path**, append `vendor\QueryBuilder4Delphi\src` (submodule or ZIP)
   or `..\QueryBuilder4Delphi\src` (separate clone) to the existing
   entries. If you chose a different layout, adjust the path relative to the
   `.dproj` file.
4. Save the [project options](https://docwiki.embarcadero.com/RADStudio/Athens/en/Delphi_Compiler)
   and the project.

## Import the units and build

Add `QueryBuilder4Delphi.Query.Core` and `QueryBuilder4Delphi.Query` to the
existing `uses` clause in the unit that builds your queries. Build the project.
If Delphi cannot find a unit, check that the search path for the active target
points to the folder containing the `.pas` files shown above.

Try the [first query](../README.md#quick-start-build-sql) without a database, or
[execute a query with FireDAC](../README.md#quick-start-execute-a-query) if you already
have a connected `TFDConnection`.

## Clone an application with submodules

For a fresh checkout, replace `APP_URL` with your application's Git URL:

```sh
git clone --recurse-submodules APP_URL
```

If you already cloned the application, run the following from its repository
root. Use the same command after pulling changes that update the submodule
or switching branches with different library versions.

```sh
git submodule update --init --recursive
```

This checks out the commit recorded by the application. If the submodule
folder is empty, run this step before opening the project in Delphi.

## Update the submodule

Choose a tag from the [release list](https://github.com/auchri/QueryBuilder4Delphi/releases).
For example, to upgrade an older checkout to `v2.0.0`, first review the
[migration guide](MIGRATION.md), then run these commands from the application root:

```sh
git -C vendor/QueryBuilder4Delphi fetch origin --tags
git -C vendor/QueryBuilder4Delphi checkout v2.0.0
```

Build and test your application. Once it works, record the new library commit
in the application repository:

```sh
git add vendor/QueryBuilder4Delphi
git commit -m "Update QueryBuilder4Delphi to v2.0.0"
```
