# .NET for Android `androidtest` template: `dotnet run -- --filter` runs every test

`dotnet run` passes the arguments after `--` to the instrumentation, but the template's `TestInstrumentation` doesn't read them.
So a filter has no effect, and nothing says so.

Issue: https://github.com/dotnet/android/issues/14365

## Run it

With .NET SDK 11.0.101, workload set 11.0.101.2 (`dotnet workload install maui-android`) and a running emulator:

```bash
dotnet run -f net11.0-android -- --filter FullyQualifiedName~TestMethod1
```

**Expected:** one test runs.

**Actual:** all three tests run, without a message.

## What is here

- An unchanged `dotnet new androidtest` project (Microsoft.Android.Templates 37.2.65).
  Its `global.json` also pins the SDK.
- `fix.patch`: read the `args` extra and pass it to the test application.
- `repro.sh`: the three jobs of [the workflow](.github/workflows/repro.yml).
  - `control` runs without a filter: three tests.
  - `bug` runs with the filter and passes while the bug is there: three tests.
  - `fix` applies the patch and runs with the filter: one test.

## Limits of the patch

`dotnet run` sends an argument of the form `KEY=VALUE` as its own extra, and joins the rest with spaces.
So the patch handles `--filter FullyQualifiedName~TestMethod1`, but not a filter with `=` or with spaces in it.
