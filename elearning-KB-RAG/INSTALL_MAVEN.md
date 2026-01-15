# Installing Maven on Windows

Maven is required to build the Java Lambda functions. Here are several ways to install it on Windows.

## Option 1: Using Chocolatey (Recommended - Easiest)

If you have Chocolatey package manager installed:

```powershell
choco install maven
```

After installation, restart your PowerShell terminal or refresh the environment:
```powershell
refreshenv
```

Verify installation:
```powershell
mvn -version
```

## Option 2: Manual Installation

### Step 1: Download Maven

1. Go to https://maven.apache.org/download.cgi
2. Download the latest `apache-maven-3.x.x-bin.zip` file (Binary zip archive)

### Step 2: Extract Maven

1. Extract the zip file to a location like `C:\Program Files\Apache\maven`
2. You should have a folder structure like: `C:\Program Files\Apache\maven\apache-maven-3.x.x`

### Step 3: Set Environment Variables

#### Using PowerShell (Current Session Only):

```powershell
$env:MAVEN_HOME = "C:\Program Files\Apache\maven\apache-maven-3.x.x"
$env:PATH = "$env:MAVEN_HOME\bin;$env:PATH"
```

#### Using System Environment Variables (Permanent):

1. Open **System Properties**:
   - Press `Win + R`, type `sysdm.cpl`, press Enter
   - Or: Right-click "This PC" → Properties → Advanced system settings

2. Click **Environment Variables**

3. Under **System variables**, click **New**:
   - Variable name: `MAVEN_HOME`
   - Variable value: `C:\Program Files\Apache\maven\apache-maven-3.x.x`
   - Click **OK**

4. Edit the **Path** variable:
   - Select `Path` → Click **Edit**
   - Click **New**
   - Add: `%MAVEN_HOME%\bin`
   - Click **OK** on all dialogs

5. **Restart PowerShell** or open a new terminal window

### Step 4: Verify Installation

```powershell
mvn -version
```

You should see output like:
```
Apache Maven 3.9.x
Maven home: C:\Program Files\Apache\maven\apache-maven-3.x.x
Java version: 17.x.x
```

## Option 3: Using Scoop (Alternative Package Manager)

If you have Scoop installed:

```powershell
scoop install maven
```

## Option 4: Using winget (Windows Package Manager)

If you have Windows 11 or Windows 10 with winget:

```powershell
winget install Apache.Maven
```

After installation, restart PowerShell and verify:
```powershell
mvn -version
```

## Troubleshooting

### Maven command not found after installation

1. **Restart PowerShell** - Environment variables only take effect in new sessions
2. **Verify PATH**: Check if Maven bin directory is in PATH:
   ```powershell
   $env:PATH -split ';' | Select-String maven
   ```
3. **Check MAVEN_HOME**: Verify the variable is set:
   ```powershell
   $env:MAVEN_HOME
   ```

### Java not found

Maven requires Java. If you get Java-related errors:

1. Install Java 17 JDK from https://adoptium.net/
2. Set `JAVA_HOME` environment variable to your Java installation directory
3. Add `%JAVA_HOME%\bin` to your PATH

### Verify Java Installation

```powershell
java -version
```

Should show Java 17 or higher.

## Quick Test

After installation, test Maven:

```powershell
mvn -version
```

If successful, you should see Maven version information. Then you can proceed with:

```powershell
.\deploy.ps1
```

