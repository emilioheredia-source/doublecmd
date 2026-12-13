{
   Double Commander
   -------------------------------------------------------------------------
   Creating Windows shortcuts (.lnk) to one or more files

   This program is free software; you can redistribute it and/or modify
   it under the terms of the GNU General Public License as published by
   the Free Software Foundation; either version 2 of the License, or
   (at your option) any later version.

   This program is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
   GNU General Public License for more details.

   You should have received a copy of the GNU General Public License
   along with this program. If not, see <http://www.gnu.org/licenses/>.
}

unit uWinShortcuts;

{$mode objfpc}{$H+}

interface

uses
  uFile;

{ Asks where to put shortcuts to Files and creates them.
  One file: asks for the shortcut's full name. Several files: asks for a
  folder and names each shortcut after its target. TargetPath (with a
  trailing delimiter) is the suggested folder. Errors are shown at the end.
  Returns True if at least one shortcut was created. }
function CreateShortcutsWithPrompt(Files: TFiles; const TargetPath: String): Boolean;

implementation

uses
  Classes, SysUtils, DCOSUtils, DCStrUtils, uFileProcs, uShowMsg, uLng, uMyWindows;

resourcestring
  rsMsgCreateShortcutsIn = 'Create shortcuts to %d files/directories in:';

const
  LinkExt = '.lnk';

type
  TOverwriteMode = (omAsk, omAll, omNone);

function LinkBaseName(AFile: TFile): String;
begin
  // A dot in a directory name does not start an extension
  if AFile.IsDirectory or (AFile.NameNoExt = EmptyStr) then
    Result:= AFile.Name
  else
    Result:= AFile.NameNoExt;
end;

function AskSingleLinkName(AFile: TFile; const TargetPath: String; LinkNames: TStrings): Boolean;
var
  LinkName: String;
begin
  LinkName:= TargetPath + LinkBaseName(AFile) + LinkExt;
  Result:= ShowInputQuery(rsMnuCreateShortcut, EmptyStr, LinkName);
  if not SameText(ExtractFileExt(LinkName), LinkExt) then
    LinkName:= LinkName + LinkExt;
  LinkNames.Add(LinkName);
end;

{ Two targets that differ only in extension would get the same shortcut
  name: the second one keeps its extension. }
function AskFolderLinkNames(Files: TFiles; const TargetPath: String; LinkNames: TStrings): Boolean;
var
  I: Integer;
  Folder, LinkName: String;
begin
  Folder:= TargetPath;
  Result:= ShowInputQuery(rsMnuCreateShortcut, Format(rsMsgCreateShortcutsIn, [Files.Count]), Folder);
  Folder:= IncludeTrailingPathDelimiter(Folder);
  for I:= 0 to Files.Count - 1 do
  begin
    LinkName:= Folder + LinkBaseName(Files[I]) + LinkExt;
    if LinkNames.IndexOf(LinkName) >= 0 then
      LinkName:= Folder + Files[I].Name + LinkExt;
    LinkNames.Add(LinkName);
  end;
end;

function AskOverwrite(const LinkName: String; Several: Boolean): TMyMsgResult;
var
  Msg: String;
begin
  Msg:= Format(rsMsgFileExistsRwrt, [WrapTextSimple(LinkName, 100)]);
  if Several then
    Result:= MsgBox(Msg, [msmbOverwrite, msmbOverwriteAll, msmbSkip, msmbSkipAll, msmbCancel],
                    msmbOverwrite, msmbCancel)
  else if msgYesNo(Msg) then
    Result:= mmrOverwrite
  else
    Result:= mmrCancel;
end;

{ Returns mmrOverwrite (write it), mmrSkip or mmrCancel. Mode keeps the
  "all" answers for the next files. }
function CheckOverwrite(const LinkName: String; Several: Boolean; var Mode: TOverwriteMode): TMyMsgResult;
begin
  if (Mode = omAll) or not mbFileExists(LinkName) then
    Exit(mmrOverwrite);
  if Mode = omNone then
    Exit(mmrSkip);
  Result:= AskOverwrite(LinkName, Several);
  case Result of
    mmrOverwriteAll: begin Mode:= omAll;  Result:= mmrOverwrite; end;
    mmrSkipAll:      begin Mode:= omNone; Result:= mmrSkip;      end;
    mmrOverwrite, mmrSkip: ;
    else Result:= mmrCancel;
  end;
end;

function TryCreateShortcut(const Target, LinkName: String; Errors: TStrings): Boolean;
begin
  try
    // Lets a new Start menu folder be typed in the prompt
    mbForceDirectory(ExtractFileDir(LinkName));
    uMyWindows.CreateShortcut(Target, LinkName);
    Result:= True;
  except
    on E: Exception do
    begin
      Errors.Add(LinkName + ': ' + E.Message);
      Result:= False;
    end;
  end;
end;

function CreateShortcuts(Files: TFiles; LinkNames: TStrings): Boolean;
var
  I: Integer;
  Mode: TOverwriteMode;
  Answer: TMyMsgResult;
  Errors: TStringList;
begin
  Result:= False;
  Mode:= omAsk;
  Errors:= TStringList.Create;
  try
    for I:= 0 to Files.Count - 1 do
    begin
      Answer:= CheckOverwrite(LinkNames[I], Files.Count > 1, Mode);
      if Answer = mmrCancel then
        Break;
      if (Answer = mmrOverwrite) and TryCreateShortcut(Files[I].FullPath, LinkNames[I], Errors) then
        Result:= True;
    end;
    if Errors.Count > 0 then
      msgError(Errors.Text);
  finally
    Errors.Free;
  end;
end;

function CreateShortcutsWithPrompt(Files: TFiles; const TargetPath: String): Boolean;
var
  Confirmed: Boolean;
  LinkNames: TStringList;
begin
  if Files.Count = 0 then
    Exit(False);
  LinkNames:= TStringList.Create;
  try
    if Files.Count = 1 then
      Confirmed:= AskSingleLinkName(Files[0], TargetPath, LinkNames)
    else
      Confirmed:= AskFolderLinkNames(Files, TargetPath, LinkNames);
    Result:= Confirmed and CreateShortcuts(Files, LinkNames);
  finally
    LinkNames.Free;
  end;
end;

end.
