<# :
:: DESC: Cindercrest Springs - Graphical 2D theme park simulator with animated rides, walking guests, visual Coaster Studio, 4 original scenarios, flat rides, launch/cutback track pieces, gravity physics test runs, R&D, Staff & Save/Load.
:: DESC: Self-compiling .NET WinForms 2D engine in a single .bat file (modular architecture for easy Python/Tkinter Linux .sh porting).
@echo off
setlocal
title Launching Cindercrest Springs...
cd /d "%~dp0"

set "CSC_PATH="
if exist "%WinDir%\Microsoft.NET\Framework64\v4.0.30319\csc.exe" (
    set "CSC_PATH=%WinDir%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
) else if exist "%WinDir%\Microsoft.NET\Framework\v4.0.30319\csc.exe" (
    set "CSC_PATH=%WinDir%\Microsoft.NET\Framework\v4.0.30319\csc.exe"
)

if not defined CSC_PATH (
    echo [ERROR] Could not find .NET C# compiler ^(csc.exe^).
    pause
    exit /b 1
)

set "EXE_OUT=%temp%\KRiLL_CindercrestSprings_v3_0.exe"
set "CS_SRC=%temp%\KRiLL_CindercrestSprings_src.cs"
set "SAVE_PATH=%temp%\krill_cindercrest_save.ini"
if exist "%~dp0..\utility" set "SAVE_PATH=%~dp0..\utility\cindercrest_save.ini"

if not exist "%EXE_OUT%" goto :DO_BUILD
for %%A in ("%~f0") do set "BAT_TS=%%~tA"
for %%B in ("%EXE_OUT%") do set "EXE_TS=%%~tB"
if /i "%~1"=="--rebuild" goto :DO_BUILD
if /i "%~1"=="--build-only" goto :DO_BUILD
goto :LAUNCH_GAME

:DO_BUILD
echo Compiling Cindercrest Springs 2D Graphical Engine...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "$raw = [System.IO.File]::ReadAllText('%~f0'); " ^
    "$m = [char]35 + [char]62; " ^
    "$i = $raw.IndexOf($m); " ^
    "$code = $raw.Substring($i + 2); " ^
    "[System.IO.File]::WriteAllText('%CS_SRC%', $code)"

"%CSC_PATH%" /nologo /target:winexe /optimize+ /reference:System.Windows.Forms.dll /reference:System.Drawing.dll /reference:System.Core.dll /out:"%EXE_OUT%" "%CS_SRC%"
set "ERR=%errorlevel%"
if exist "%CS_SRC%" del "%CS_SRC%" >nul 2>&1
if %ERR% neq 0 (
    echo [ERROR] Compilation failed!
    pause
    exit /b 1
)

:LAUNCH_GAME
if /i "%~1"=="--build-only" exit /b 0
start "" "%EXE_OUT%" "%SAVE_PATH%"
exit /b 0
#>
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Linq;
using System.Windows.Forms;

namespace CindercrestSprings
{
    public class RideSlot
    {
        public bool Used;
        public string Name = "Empty Plot";
        public string Type = "NONE"; // FLAT, GENTLE, THRILL, WATER, COASTER
        public string IconKey = "";
        public int Excitement;
        public int Intensity;
        public int Nausea;
        public int TicketPrice;
        public int Upkeep;
        public int Reliability = 95;
        public bool Broken;
        public bool Open = true;
        public int Level = 1;
        public int Riders;
        public int Revenue;
        public List<int> CoasterSegments = new List<int>();
    }

    public class GuestDot
    {
        public float X;
        public float Y;
        public float VX;
        public float VY;
        public Color Shirt;
    }

    public class RainDrop
    {
        public float X;
        public float Y;
        public float Speed;
    }

    public class ParkState
    {
        public string SaveFilePath;
        public int ScenId = 1;
        public string ParkName = "Cindercrest Springs";
        public int Climate = 1; // 1=Forest, 2=Desert, 3=Lake
        public int Day = 1, Month = 1, Year = 1;
        public int Cash = 10000;
        public int Loan = 0, MaxLoan = 25000;
        public int EntryFee = 15;
        public int Guests = 35, MaxGuests = 120, PeakGuests = 35;
        public int Rating = 650, Happiness = 76, Cleanliness = 86;
        public int Litter = 5, Vandalism = 0;
        public int SceneryPts = 10, SceneryCount = 1;

        public int GoalDays = 30, GoalGuests = 350, GoalRating = 700;
        public bool ScenWon = false;
        public bool GameLost = false;

        public int StaffHandy = 1, StaffMech = 1, StaffSec = 0, StaffEnt = 0;
        public int RdLevel = 1, RdProg = 0;
        public bool UnlockSlide, UnlockDrop, UnlockKarts, UnlockVR, UnlockGiga, UnlockSwing, UnlockRotor, UnlockCarpet;

        public string MktName = "None";
        public int MktDays = 0, MktBonus = 0;

        public int StallBurger, StallFries, StallDrink, StallIceCream, StallShop, StallRestroom;

        public int LastTicketInc, LastRideInc, LastStallInc, LastUpkeep, LastWages, LastInterest, LastNet, TotalProfit;
        public int CoastersBuilt;
        public int ActiveRides = 1, BrokenCount = 0;

        public bool AchCoaster, AchThrill, AchClean, AchCrowd, AchFiveStar, AchRich, AchResearch, AchScen;

        public string Weather = "Sunny";
        public int TempF = 74;
        public string EventMsg = "Gates are open! Click any empty plot to build rides or open Coaster Studio.";
        public string Thought1 = "This park looks promising!";
        public string Thought2 = "I wonder what roller coaster they will build first.";

        public RideSlot[] Plots = new RideSlot[10];
        public Random Rng = new Random();

        public ParkState(string savePath)
        {
            SaveFilePath = savePath;
            for (int i = 0; i < 10; i++) Plots[i] = new RideSlot();
        }

        public void InitScenario(int scenId)
        {
            ScenId = scenId;
            Day = 1; Month = 1; Year = 1;
            Loan = 0; EntryFee = 15; Guests = 35; PeakGuests = 35;
            Happiness = 76; Cleanliness = 86; Litter = 5; Vandalism = 0;
            SceneryPts = 10; SceneryCount = 1;
            StaffHandy = 1; StaffMech = 1; StaffSec = 0; StaffEnt = 0;
            RdLevel = 1; RdProg = 0;
            UnlockSlide = UnlockDrop = UnlockKarts = UnlockVR = UnlockGiga = UnlockSwing = UnlockRotor = UnlockCarpet = false;
            MktName = "None"; MktDays = 0; MktBonus = 0;
            StallBurger = StallFries = StallDrink = StallIceCream = StallShop = StallRestroom = 0;
            LastTicketInc = LastRideInc = LastStallInc = LastUpkeep = LastWages = LastInterest = LastNet = TotalProfit = 0;
            CoastersBuilt = 0; ScenWon = false; GameLost = false;
            AchCoaster = AchThrill = AchClean = AchCrowd = AchFiveStar = AchRich = AchResearch = AchScen = false;
            Weather = "Sunny"; TempF = 74;
            EventMsg = "Gates are open! Click any empty plot on the map to build.";
            Thought1 = "This park looks promising!";
            Thought2 = "I wonder what roller coaster they will build first.";

            for (int i = 0; i < 10; i++) Plots[i] = new RideSlot();

            if (scenId == 1)
            {
                ParkName = "Cindercrest Springs"; Cash = 10000; GoalDays = 30; GoalGuests = 350; GoalRating = 700; Climate = 1;
            }
            else if (scenId == 2)
            {
                ParkName = "Sunscorch Gulch"; Cash = 14000; GoalDays = 40; GoalGuests = 500; GoalRating = 750; Climate = 2; TempF = 92;
            }
            else if (scenId == 3)
            {
                ParkName = "Willowmere Lagoon"; Cash = 12500; GoalDays = 45; GoalGuests = 600; GoalRating = 800; Climate = 3; SceneryPts = 25;
            }
            else
            {
                ParkName = "Cindercrest Mega Midway"; Cash = 50000; GoalDays = 0; GoalGuests = 0; GoalRating = 0; Climate = 1;
            }

            Plots[0] = new RideSlot
            {
                Used = true,
                Name = "Classic Carousel",
                Type = "FLAT",
                IconKey = "CAROUSEL",
                Excitement = 32,
                Intensity = 12,
                Nausea = 8,
                TicketPrice = 4,
                Upkeep = 35,
                Reliability = 96,
                Open = true,
                Level = 1
            };

            CalcStats();
        }

        public void CalcStats()
        {
            ActiveRides = 0;
            BrokenCount = 0;
            MaxGuests = 85 + SceneryCount * 15;
            for (int i = 0; i < 10; i++)
            {
                if (!Plots[i].Used) continue;
                MaxGuests += 55 + Plots[i].Level * 15;
                if (Plots[i].Open)
                {
                    if (Plots[i].Broken) BrokenCount++;
                    else ActiveRides++;
                }
            }

            Rating = (Happiness * 5) + (Cleanliness * 3) + (ActiveRides * 22) + (SceneryCount * 8) - (BrokenCount * 35);
            if (Guests >= 100) Rating += 45;
            if (Guests >= 300) Rating += 55;
            if (CoastersBuilt >= 1) Rating += 40;
            if (Rating < 50) Rating = 50;
            if (Rating > 999) Rating = 999;
        }

        public void SimulateOneDay()
        {
            if (GameLost) return;
            Day++;
            Month = ((Day - 1) / 30) % 12 + 1;
            Year = (Day - 1) / 360 + 1;

            int wroll = Rng.Next(100);
            if (Climate == 2)
            {
                if (wroll < 65) { Weather = "Sunny"; TempF = 94; }
                else if (wroll < 90) { Weather = "Hot Wind"; TempF = 99; }
                else { Weather = "Rainy"; TempF = 76; }
            }
            else if (Climate == 3)
            {
                if (wroll < 45) { Weather = "Sunny"; TempF = 75; }
                else if (wroll < 70) { Weather = "Breezy"; TempF = 68; }
                else if (wroll < 90) { Weather = "Rainy"; TempF = 61; }
                else { Weather = "Storm"; TempF = 58; }
            }
            else
            {
                if (wroll < 55) { Weather = "Sunny"; TempF = 76; }
                else if (wroll < 80) { Weather = "Breezy"; TempF = 70; }
                else if (wroll < 94) { Weather = "Rainy"; TempF = 62; }
                else { Weather = "Storm"; TempF = 57; }
            }

            int totalExc = 0;
            ActiveRides = 0;
            BrokenCount = 0;
            LastRideInc = 0;
            LastUpkeep = 0;
            MaxGuests = 85 + SceneryCount * 15;

            for (int i = 0; i < 10; i++)
            {
                RideSlot r = Plots[i];
                if (!r.Used) continue;
                MaxGuests += 55 + r.Level * 15;
                if (!r.Open) continue;
                LastUpkeep += r.Upkeep;

                if (r.Broken)
                {
                    BrokenCount++;
                    int repChance = 25 + StaffMech * 28;
                    if (Rng.Next(100) < repChance)
                    {
                        r.Broken = false;
                        EventMsg = "Mechanic repaired " + r.Name + " and reopened it!";
                    }
                }
                else
                {
                    int brkRisk = Math.Max(1, 100 - r.Reliability - StaffMech * 2);
                    if (Rng.Next(100) < brkRisk)
                    {
                        r.Broken = true;
                        BrokenCount++;
                        EventMsg = "Breakdown! " + r.Name + " stalled and needs a Mechanic.";
                    }
                    else
                    {
                        ActiveRides++;
                        int effExc = r.Excitement + (r.Level - 1) * 10;
                        totalExc += effExc;
                        int demand = (Guests * effExc) / 140;
                        if (Weather == "Rainy" && r.Type == "COASTER") demand = (demand * 75) / 100;
                        if (Weather == "Storm" && r.Type == "COASTER") demand = (demand * 45) / 100;
                        if (r.TicketPrice * 4 > effExc) demand /= 3;
                        if (demand < 4) demand = 4;
                        int cap = 35 + r.Level * 20;
                        if (demand > cap) demand = cap;
                        r.Riders += demand;
                        int earned = demand * r.TicketPrice;
                        r.Revenue += earned;
                        LastRideInc += earned;
                    }
                }
            }

            int fairEntry = 10 + ActiveRides * 5 + SceneryCount * 2;
            int entryDiff = EntryFee - fairEntry;
            int newArr = 12 + (totalExc / 16) + MktBonus + (SceneryPts / 4);
            if (Weather == "Rainy") newArr = (newArr * 70) / 100;
            if (Weather == "Storm") newArr = (newArr * 45) / 100;
            if (entryDiff > 0) newArr -= entryDiff;
            if (newArr < 2) newArr = 2;

            int depart = Math.Max(2, (Guests / 8) + (100 - Happiness) / 5);
            Guests = Math.Max(10, Math.Min(MaxGuests, Guests + newArr - depart));
            if (Guests > PeakGuests) PeakGuests = Guests;
            LastTicketInc = newArr * EntryFee;

            int foodDemand = Guests / 3;
            int drinkDemand = Guests / 3;
            if (TempF >= 85) drinkDemand = (drinkDemand * 145) / 100;
            int shopDemand = Guests / 6;
            if (Weather == "Rainy") shopDemand = (shopDemand * 150) / 100;

            LastStallInc = 0;
            if (StallBurger > 0) LastStallInc += foodDemand * 4;
            if (StallFries > 0) LastStallInc += foodDemand * 3;
            if (StallDrink > 0) LastStallInc += drinkDemand * 3;
            if (StallIceCream > 0) LastStallInc += drinkDemand * 4;
            if (StallShop > 0) LastStallInc += shopDemand * 6;
            if (StallRestroom > 0) LastStallInc += Guests / 4;

            Litter = Math.Max(0, Math.Min(100, Litter + (Guests / 22) + StallBurger + StallFries - (StaffHandy * 10)));
            int newVand = Math.Max(0, (Guests / 65) - (StaffSec * 8));
            Vandalism = Math.Max(0, Math.Min(50, Vandalism + newVand - (StaffSec * 4)));
            Cleanliness = Math.Max(10, 100 - Litter - Vandalism);

            int needPen = 0;
            if (Guests > 60)
            {
                if (StallBurger == 0 && StallFries == 0) needPen += 10;
                if (StallDrink == 0 && StallIceCream == 0) needPen += 10;
                if (StallRestroom == 0) needPen += 12;
            }
            Happiness = 55 + (ActiveRides * 4) + (StaffEnt * 5) + (SceneryCount * 2) - (BrokenCount * 8) - needPen - ((100 - Cleanliness) / 3);
            if (entryDiff > 12) Happiness -= 10;
            Happiness = Math.Max(5, Math.Min(99, Happiness));

            LastWages = (StaffHandy * 45) + (StaffMech * 65) + (StaffSec * 50) + (StaffEnt * 40);
            int rdCost = RdLevel == 1 ? 75 : (RdLevel == 2 ? 160 : (RdLevel == 3 ? 300 : 0));
            LastInterest = (Loan * 2) / 100;
            LastNet = LastTicketInc + LastRideInc + LastStallInc - LastUpkeep - LastWages - rdCost - LastInterest;
            Cash += LastNet;
            TotalProfit += LastNet;

            if (MktDays > 0)
            {
                MktDays--;
                if (MktDays == 0) { MktName = "None"; MktBonus = 0; }
            }

            if (RdLevel > 0)
            {
                RdProg += RdLevel * 14;
                if (RdProg >= 100)
                {
                    RdProg -= 100;
                    if (!UnlockSlide) { UnlockSlide = true; EventMsg = "R&D Breakthrough: Mega Water Slide unlocked!"; }
                    else if (!UnlockDrop) { UnlockDrop = true; EventMsg = "R&D Breakthrough: Space Drop Tower unlocked!"; }
                    else if (!UnlockKarts) { UnlockKarts = true; EventMsg = "R&D Breakthrough: Cyber Go-Karts unlocked!"; }
                    else if (!UnlockVR) { UnlockVR = true; EventMsg = "R&D Breakthrough: VR Motion Simulator unlocked!"; }
                    else if (!UnlockGiga) { UnlockGiga = true; AchResearch = true; EventMsg = "R&D Breakthrough: Hyper Giga Coaster unlocked!"; }
                    else if (!UnlockSwing) { UnlockSwing = true; EventMsg = "R&D Breakthrough: Sky Slinger unlocked!"; }
                    else if (!UnlockRotor) { UnlockRotor = true; EventMsg = "R&D Breakthrough: Vortex Rotor unlocked!"; }
                    else if (!UnlockCarpet) { UnlockCarpet = true; EventMsg = "R&D Breakthrough: Flying Carpet unlocked!"; }
                }
            }

            if (Rng.Next(100) < 15)
            {
                int et = Rng.Next(5);
                if (et == 0)
                {
                    int bonus = 300 + ActiveRides * 50;
                    Cash += bonus;
                    EventMsg = "Park won Cleanest & Best Value Award! Prize: +$" + bonus;
                }
                else if (et == 1 && Guests > 50)
                {
                    Guests = Math.Min(MaxGuests, Guests + 35);
                    EventMsg = "A viral coaster video brought +35 surprise guests!";
                }
                else if (et == 2)
                {
                    if (StaffMech == 0) { Cash -= 250; EventMsg = "Safety inspector fined the park $250 (0 Mechanics!)."; }
                    else EventMsg = "Safety inspector praised your maintenance crew.";
                }
                else if (et == 3)
                {
                    Litter = Math.Min(100, Litter + 12);
                    EventMsg = "Busy crowds left extra litter on the main midway.";
                }
                else if (et == 4 && CoastersBuilt >= 1)
                {
                    Happiness = Math.Min(99, Happiness + 6);
                    EventMsg = "Thrill-seekers are raving about your custom roller coaster!";
                }
            }

            Thought1 = "This park is fun, especially the gentle rides.";
            if (CoastersBuilt >= 1) Thought1 = "That custom roller coaster gave me awesome airtime!";
            if (BrokenCount > 0) Thought1 = "Too bad a ride broke down while I was walking over.";
            if (Cleanliness < 60) Thought1 = "The paths are getting messy. Hire more Handymen!";
            if (StallDrink == 0 && TempF >= 85) Thought1 = "It's so hot and there are no drink stalls!";
            if (StallRestroom == 0 && Guests > 60) Thought1 = "I really need to find a restroom soon...";

            Thought2 = "Nice scenery around the midway.";
            if (StaffEnt >= 1) Thought2 = "The mascot entertainer made the queue fly by!";
            if (Happiness >= 85) Thought2 = "Best theme park day ever! Great value for money.";
            if (StallBurger == 0 && StallFries == 0 && Guests > 65) Thought2 = "I'm starving! Where is the food court?";
            if (entryDiff > 15) Thought2 = "The $" + EntryFee + " park entry ticket feels pretty steep.";

            CalcStats();

            if (CoastersBuilt >= 1) AchCoaster = true;
            if (Cleanliness >= 95 && Guests >= 150) AchClean = true;
            if (Cash >= 50000) AchRich = true;
            if (Rating >= 900) AchFiveStar = true;
            if (Guests >= 500) AchCrowd = true;

            if (Cash < -3000 || Rating < 150) GameLost = true;
            if (GoalDays > 0 && !ScenWon && Day >= GoalDays && Guests >= GoalGuests && Rating >= GoalRating)
            {
                ScenWon = true;
                AchScen = true;
            }
        }

        public void Save()
        {
            List<string> lines = new List<string>
            {
                "ScenId=" + ScenId, "ParkName=" + ParkName, "Climate=" + Climate,
                "Day=" + Day, "Month=" + Month, "Year=" + Year,
                "Cash=" + Cash, "Loan=" + Loan, "EntryFee=" + EntryFee,
                "Guests=" + Guests, "PeakGuests=" + PeakGuests, "Rating=" + Rating,
                "Happiness=" + Happiness, "Cleanliness=" + Cleanliness, "Litter=" + Litter, "Vandalism=" + Vandalism,
                "SceneryPts=" + SceneryPts, "SceneryCount=" + SceneryCount,
                "GoalDays=" + GoalDays, "GoalGuests=" + GoalGuests, "GoalRating=" + GoalRating, "ScenWon=" + ScenWon,
                "StaffHandy=" + StaffHandy, "StaffMech=" + StaffMech, "StaffSec=" + StaffSec, "StaffEnt=" + StaffEnt,
                "RdLevel=" + RdLevel, "RdProg=" + RdProg,
                "UnlockSlide=" + UnlockSlide, "UnlockDrop=" + UnlockDrop, "UnlockKarts=" + UnlockKarts, "UnlockVR=" + UnlockVR, "UnlockGiga=" + UnlockGiga,
                "UnlockSwing=" + UnlockSwing, "UnlockRotor=" + UnlockRotor, "UnlockCarpet=" + UnlockCarpet,
                "StallBurger=" + StallBurger, "StallFries=" + StallFries, "StallDrink=" + StallDrink,
                "StallIceCream=" + StallIceCream, "StallShop=" + StallShop, "StallRestroom=" + StallRestroom,
                "CoastersBuilt=" + CoastersBuilt, "TotalProfit=" + TotalProfit,
                "AchCoaster=" + AchCoaster, "AchThrill=" + AchThrill, "AchClean=" + AchClean, "AchCrowd=" + AchCrowd,
                "AchFiveStar=" + AchFiveStar, "AchRich=" + AchRich, "AchResearch=" + AchResearch, "AchScen=" + AchScen
            };
            for (int i = 0; i < 10; i++)
            {
                RideSlot r = Plots[i];
                string segs = string.Join(",", r.CoasterSegments.Select(x => x.ToString()).ToArray());
                lines.Add(string.Format("Plot{0}={1}|{2}|{3}|{4}|{5}|{6}|{7}|{8}|{9}|{10}|{11}|{12}|{13}|{14}|{15}|{16}",
                    i, r.Used, r.Name.Replace("|", " "), r.Type, r.IconKey, r.Excitement, r.Intensity, r.Nausea,
                    r.TicketPrice, r.Upkeep, r.Reliability, r.Broken, r.Open, r.Level, r.Riders, r.Revenue, segs));
            }
            string dir = Path.GetDirectoryName(SaveFilePath);
            if (!string.IsNullOrEmpty(dir) && !Directory.Exists(dir)) Directory.CreateDirectory(dir);
            File.WriteAllLines(SaveFilePath, lines.ToArray());
        }

        public bool Load()
        {
            if (!File.Exists(SaveFilePath)) return false;
            try
            {
                var dict = new Dictionary<string, string>();
                foreach (string line in File.ReadAllLines(SaveFilePath))
                {
                    string[] kv = line.Split(new char[] { '=' }, 2);
                    if (kv.Length == 2) dict[kv[0]] = kv[1];
                }
                ScenId = int.Parse(dict["ScenId"]);
                ParkName = dict["ParkName"];
                Climate = int.Parse(dict["Climate"]);
                Day = int.Parse(dict["Day"]); Month = int.Parse(dict["Month"]); Year = int.Parse(dict["Year"]);
                Cash = int.Parse(dict["Cash"]); Loan = int.Parse(dict["Loan"]); EntryFee = int.Parse(dict["EntryFee"]);
                Guests = int.Parse(dict["Guests"]); PeakGuests = int.Parse(dict["PeakGuests"]); Rating = int.Parse(dict["Rating"]);
                Happiness = int.Parse(dict["Happiness"]); Cleanliness = int.Parse(dict["Cleanliness"]);
                Litter = int.Parse(dict["Litter"]); Vandalism = int.Parse(dict["Vandalism"]);
                SceneryPts = int.Parse(dict["SceneryPts"]); SceneryCount = int.Parse(dict["SceneryCount"]);
                GoalDays = int.Parse(dict["GoalDays"]); GoalGuests = int.Parse(dict["GoalGuests"]); GoalRating = int.Parse(dict["GoalRating"]);
                ScenWon = bool.Parse(dict["ScenWon"]);
                StaffHandy = int.Parse(dict["StaffHandy"]); StaffMech = int.Parse(dict["StaffMech"]);
                StaffSec = int.Parse(dict["StaffSec"]); StaffEnt = int.Parse(dict["StaffEnt"]);
                RdLevel = int.Parse(dict["RdLevel"]); RdProg = int.Parse(dict["RdProg"]);
                UnlockSlide = bool.Parse(dict["UnlockSlide"]); UnlockDrop = bool.Parse(dict["UnlockDrop"]);
                UnlockKarts = bool.Parse(dict["UnlockKarts"]); UnlockVR = bool.Parse(dict["UnlockVR"]); UnlockGiga = bool.Parse(dict["UnlockGiga"]);
                UnlockSwing = dict.ContainsKey("UnlockSwing") && bool.Parse(dict["UnlockSwing"]);
                UnlockRotor = dict.ContainsKey("UnlockRotor") && bool.Parse(dict["UnlockRotor"]);
                UnlockCarpet = dict.ContainsKey("UnlockCarpet") && bool.Parse(dict["UnlockCarpet"]);
                StallBurger = int.Parse(dict["StallBurger"]); StallFries = int.Parse(dict["StallFries"]);
                StallDrink = int.Parse(dict["StallDrink"]); StallIceCream = int.Parse(dict["StallIceCream"]);
                StallShop = int.Parse(dict["StallShop"]); StallRestroom = int.Parse(dict["StallRestroom"]);
                CoastersBuilt = int.Parse(dict["CoastersBuilt"]); TotalProfit = int.Parse(dict["TotalProfit"]);
                AchCoaster = bool.Parse(dict["AchCoaster"]); AchThrill = bool.Parse(dict["AchThrill"]);
                AchClean = bool.Parse(dict["AchClean"]); AchCrowd = bool.Parse(dict["AchCrowd"]);
                AchFiveStar = bool.Parse(dict["AchFiveStar"]); AchRich = bool.Parse(dict["AchRich"]);
                AchResearch = bool.Parse(dict["AchResearch"]); AchScen = bool.Parse(dict["AchScen"]);

                for (int i = 0; i < 10; i++)
                {
                    Plots[i] = new RideSlot();
                    string pval;
                    if (dict.TryGetValue("Plot" + i, out pval))
                    {
                        string[] f = pval.Split('|');
                        if (f.Length >= 15)
                        {
                            RideSlot r = Plots[i];
                            r.Used = bool.Parse(f[0]); r.Name = f[1]; r.Type = f[2]; r.IconKey = f[3];
                            r.Excitement = int.Parse(f[4]); r.Intensity = int.Parse(f[5]); r.Nausea = int.Parse(f[6]);
                            r.TicketPrice = int.Parse(f[7]); r.Upkeep = int.Parse(f[8]); r.Reliability = int.Parse(f[9]);
                            r.Broken = bool.Parse(f[10]); r.Open = bool.Parse(f[11]); r.Level = int.Parse(f[12]);
                            r.Riders = int.Parse(f[13]); r.Revenue = int.Parse(f[14]);
                            if (f.Length >= 16 && !string.IsNullOrEmpty(f[15]))
                            {
                                foreach (string s in f[15].Split(','))
                                {
                                    int v;
                                    if (int.TryParse(s, out v)) r.CoasterSegments.Add(v);
                                }
                            }
                        }
                    }
                }
                GameLost = false;
                EventMsg = "Saved park loaded successfully!";
                CalcStats();
                return true;
            }
            catch { return false; }
        }
    }

    public class DoubleBufferedViewport : Panel
    {
        public DoubleBufferedViewport()
        {
            this.DoubleBuffered = true;
            this.SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer, true);
            this.UpdateStyles();
        }
    }

    public class CoasterStudioForm : Form
    {
        private ParkState park;
        private int selectedChassis = 0; // 0..4
        private string[] chNames = { "Wooden Twister", "Steel Looping", "Inverted Coaster", "Junior Mine Train", "Hyper Giga Coaster" };
        private int[] chCosts = { 3200, 4600, 5800, 2600, 9500 };
        private int[] chExc = { 42, 46, 50, 36, 58 };
        private int[] chInt = { 28, 36, 40, 20, 42 };
        private int[] chNau = { 16, 22, 26, 10, 22 };
        private int[] chUpk = { 90, 120, 150, 70, 210 };
        private Color[] chCols = { Color.FromArgb(205, 130, 75), Color.FromArgb(88, 166, 235), Color.FromArgb(185, 105, 225), Color.FromArgb(215, 175, 70), Color.FromArgb(235, 95, 95) };

        private List<int> segs = new List<int>();
        private string[] segNames = { "", "Lift Hill", "Steep Drop", "Camelback", "Vert Loop", "Corkscrew", "Helix", "Tunnel", "Splash", "Brake Run", "Standard Hill", "Standard Drop", "Cutback Turn", "Launch Track" };
        private int[] segCost = { 0, 250, 320, 280, 500, 480, 300, 380, 420, 180, 220, 260, 360, 620 };
        private int[] segExc = { 0, 4, 9, 7, 11, 10, 6, 8, 9, 1, 6, 7, 8, 13 };
        private int[] segInt = { 0, 3, 8, 4, 12, 11, 6, 5, 4, -4, 3, 6, 7, 8 };
        private int[] segNau = { 0, 1, 5, 4, 9, 10, 6, 3, 2, -6, 2, 4, 5, 3 };

        private DoubleBufferedViewport canvas;
        private ComboBox cmbChassis;
        private TextBox txtName;
        private Label lblStats, lblWarn, lblCost;
        private Timer animTimer;
        private bool testing = false;
        private float trainDist = 0f, trainSpeed = 0f, trainTime = 0f, topSpeed = 0f;
        private int testResult = 0; // 0=idle, 1=passed, -1=failed
        private string testStatus = "";
        private int targetPlot;
        private const float GravityPx = 520f;

        private class TrackNode
        {
            public float X, Y, Dist;
            public int Mode; // 0=free, 1=lift, 2=launch, 3=brake
        }

        public CoasterStudioForm(ParkState state, int plotIndex)
        {
            park = state;
            targetPlot = plotIndex;
            this.Text = "Coaster Studio - Visual Track Designer (Plot " + (plotIndex + 1) + ")";
            this.Size = new Size(820, 620);
            this.StartPosition = FormStartPosition.CenterParent;
            this.FormBorderStyle = FormBorderStyle.FixedDialog;
            this.MaximizeBox = false;
            this.BackColor = Color.FromArgb(24, 26, 32);
            this.ForeColor = Color.White;

            Label lblTop = new Label { Text = "COASTER STUDIO - DESIGN & TEST YOUR CUSTOM ROLLER COASTER", Font = new Font("Segoe UI", 12.5f, FontStyle.Bold), ForeColor = Color.FromArgb(72, 185, 155), Location = new Point(16, 10), AutoSize = true };
            this.Controls.Add(lblTop);

            canvas = new DoubleBufferedViewport { Location = new Point(16, 42), Size = new Size(772, 235), BackColor = Color.FromArgb(18, 22, 30) };
            canvas.Paint += Canvas_Paint;
            this.Controls.Add(canvas);

            Label lblCh = new Label { Text = "Coaster Type:", Location = new Point(16, 290), AutoSize = true, Font = new Font("Segoe UI", 9.5f, FontStyle.Bold) };
            this.Controls.Add(lblCh);

            cmbChassis = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Location = new Point(115, 287), Size = new Size(235, 26), Font = new Font("Segoe UI", 9.5f) };
            for (int i = 0; i < 5; i++)
            {
                string lockTag = (i == 4 && !park.UnlockGiga) ? " [LOCKED R&D]" : " ($" + chCosts[i] + ")";
                cmbChassis.Items.Add(chNames[i] + lockTag);
            }
            cmbChassis.SelectedIndex = 0;
            cmbChassis.SelectedIndexChanged += (s, e) =>
            {
                if (cmbChassis.SelectedIndex == 4 && !park.UnlockGiga)
                {
                    MessageBox.Show("Unlock Hyper Giga Coaster via R&D Research first!", "Coaster Studio");
                    cmbChassis.SelectedIndex = selectedChassis;
                    return;
                }
                selectedChassis = cmbChassis.SelectedIndex;
                StopTest();
                UpdateStats();
                canvas.Invalidate();
            };
            this.Controls.Add(cmbChassis);

            Label lblNm = new Label { Text = "Coaster Name:", Location = new Point(370, 290), AutoSize = true, Font = new Font("Segoe UI", 9.5f, FontStyle.Bold) };
            this.Controls.Add(lblNm);

            txtName = new TextBox { Location = new Point(475, 287), Size = new Size(313, 25), BackColor = Color.FromArgb(35, 38, 48), ForeColor = Color.White, Font = new Font("Segoe UI", 9.5f), Text = "Krill Cyclone" };
            this.Controls.Add(txtName);

            lblStats = new Label { Location = new Point(16, 323), Size = new Size(500, 22), Font = new Font("Segoe UI", 10f, FontStyle.Bold), ForeColor = Color.FromArgb(88, 166, 235) };
            this.Controls.Add(lblStats);

            lblCost = new Label { Location = new Point(525, 323), Size = new Size(265, 22), Font = new Font("Segoe UI", 10f, FontStyle.Bold), ForeColor = Color.FromArgb(240, 195, 85), TextAlign = ContentAlignment.MiddleRight };
            this.Controls.Add(lblCost);

            lblWarn = new Label { Location = new Point(16, 347), Size = new Size(772, 18), Font = new Font("Segoe UI", 8.5f), ForeColor = Color.FromArgb(235, 115, 98) };
            this.Controls.Add(lblWarn);

            int bx = 16, by = 374;
            for (int i = 1; i <= 13; i++)
            {
                int piece = i;
                Button b = new Button
                {
                    Text = segNames[i] + "\n+$" + segCost[i],
                    Location = new Point(bx + ((i - 1) % 5) * 155, by + ((i - 1) / 5) * 44),
                    Size = new Size(148, 38),
                    FlatStyle = FlatStyle.Flat,
                    BackColor = Color.FromArgb(42, 46, 58),
                    ForeColor = Color.White,
                    Font = new Font("Segoe UI", 8.5f, FontStyle.Bold)
                };
                b.FlatAppearance.BorderColor = Color.FromArgb(72, 185, 155);
                b.Click += (s, e) => AddPiece(piece);
                this.Controls.Add(b);
            }

            Button btnUndo = new Button { Text = "Undo Piece", Location = new Point(636, 462), Size = new Size(148, 38), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(70, 50, 55), ForeColor = Color.White, Font = new Font("Segoe UI", 8.5f, FontStyle.Bold) };
            btnUndo.FlatAppearance.BorderSize = 0;
            btnUndo.Click += (s, e) => { if (segs.Count > 0) { StopTest(); segs.RemoveAt(segs.Count - 1); UpdateStats(); canvas.Invalidate(); } };
            this.Controls.Add(btnUndo);

            Button btnTest = new Button { Text = "RUN TEST TRAIN", Location = new Point(16, 518), Size = new Size(240, 34), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(88, 166, 235), ForeColor = Color.White, Font = new Font("Segoe UI", 9.5f, FontStyle.Bold) };
            btnTest.FlatAppearance.BorderSize = 0;
            btnTest.Click += (s, e) =>
            {
                if (segs.Count < 3) { MessageBox.Show("Add at least 3 track pieces first!", "Coaster Studio"); return; }
                StartTest();
            };
            this.Controls.Add(btnTest);

            Button btnBuild = new Button { Text = "BUILD & OPEN COASTER", Location = new Point(270, 518), Size = new Size(340, 34), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(72, 185, 155), ForeColor = Color.White, Font = new Font("Segoe UI", 10f, FontStyle.Bold) };
            btnBuild.FlatAppearance.BorderSize = 0;
            btnBuild.Click += BtnBuild_Click;
            this.Controls.Add(btnBuild);

            Button btnCancel = new Button { Text = "Cancel", Location = new Point(625, 518), Size = new Size(159, 34), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(55, 58, 70), ForeColor = Color.White };
            btnCancel.FlatAppearance.BorderSize = 0;
            btnCancel.Click += (s, e) => this.Close();
            this.Controls.Add(btnCancel);

            animTimer = new Timer { Interval = 16 };
            animTimer.Tick += (s, e) =>
            {
                if (!testing) return;
                if (!AdvanceTest(0.016f))
                {
                    testing = false;
                    animTimer.Stop();
                    UpdateStats();
                }
                canvas.Invalidate();
            };
            this.FormClosed += (s, e) => { animTimer.Stop(); animTimer.Dispose(); };

            segs.Add(1); segs.Add(2); segs.Add(3);
            UpdateStats();
        }

        private void AddPiece(int p)
        {
            if (segs.Count >= 10) { MessageBox.Show("Max 10 track pieces reached!", "Coaster Studio"); return; }
            StopTest();
            segs.Add(p);
            UpdateStats();
            canvas.Invalidate();
        }

        private void StartTest()
        {
            testing = true;
            testResult = 0;
            trainDist = 0f;
            trainSpeed = 150f;
            trainTime = 0f;
            topSpeed = trainSpeed;
            testStatus = "Test run starting...";
            animTimer.Start();
        }

        private void StopTest()
        {
            testing = false;
            testResult = 0;
            testStatus = "";
            animTimer.Stop();
        }

        private bool AdvanceTest(float dt)
        {
            List<TrackNode> path = BuildTrackPath(canvas.Width, canvas.Height, null, null);
            if (path.Count < 2) return false;
            float total = path[path.Count - 1].Dist;
            int idx = 0;
            while (idx < path.Count - 2 && path[idx + 1].Dist < trainDist) idx++;
            TrackNode a = path[idx], b = path[idx + 1];
            float segLen = b.Dist - a.Dist;
            float slope = segLen > 0.001f ? (b.Y - a.Y) / segLen : 0f;
            int mode = b.Mode;

            if (mode == 1)
            {
                trainSpeed = 160f;
            }
            else if (mode == 2)
            {
                trainSpeed = Math.Min(520f, trainSpeed + 1250f * dt);
            }
            else if (mode == 3)
            {
                trainSpeed = Math.Max(90f, trainSpeed - 900f * dt);
            }
            else
            {
                float accel = GravityPx * slope - 0.06f * trainSpeed;
                trainSpeed += accel * dt;
                if (trainSpeed <= 0f)
                {
                    trainSpeed = 0f;
                    testResult = -1;
                    testStatus = "TEST FAILED: Train stalled on a hill! Add a Lift Hill or Launch Track before it.";
                    return false;
                }
            }

            if (trainSpeed > topSpeed) topSpeed = trainSpeed;
            trainDist += trainSpeed * dt;
            trainTime += dt;
            if (trainDist >= total)
            {
                trainDist = total;
                testResult = 1;
                float avg = trainTime > 0.01f ? total / trainTime : 0f;
                testStatus = string.Format("TEST PASSED! Top speed: {0:N0} km/h | Avg: {1:N0} km/h | Time: {2:0.0}s", topSpeed * 0.25f, avg * 0.25f, trainTime);
                return false;
            }
            lblWarn.Text = string.Format("Test Run: {0:N0} km/h   |   Distance: {1:N0}/{2:N0} px   |   Segments: {3}/10", trainSpeed * 0.25f, trainDist, total, segs.Count);
            return true;
        }

        private void CalcTotals(out int cost, out int exc, out int inten, out int nau)
        {
            cost = chCosts[selectedChassis];
            exc = chExc[selectedChassis];
            inten = chInt[selectedChassis];
            nau = chNau[selectedChassis];
            foreach (int s in segs)
            {
                cost += segCost[s];
                exc += segExc[s];
                inten += segInt[s];
                nau += segNau[s];
            }
            if (inten < 10) inten = 10;
            if (nau < 5) nau = 5;
        }

        private void UpdateStats()
        {
            int cost, exc, inten, nau;
            CalcTotals(out cost, out exc, out inten, out nau);
            lblStats.Text = string.Format("Segments: {0}/10   |   Excitement: {1}   |   Intensity: {2}   |   Nausea: {3}", segs.Count, exc, inten, nau);
            lblCost.Text = string.Format("Cost: ${0:N0} (Cash: ${1:N0})", cost, park.Cash);
            if (!string.IsNullOrEmpty(testStatus)) { lblWarn.Text = testStatus; return; }
            if (inten > 98) lblWarn.Text = "Warning: Extreme G-forces! Add a Brake Run to keep guests comfortable.";
            else if (nau > 85) lblWarn.Text = "Warning: High nausea! Guests may feel sick after riding.";
            else lblWarn.Text = "Track blueprint looks great! Click 'RUN TEST TRAIN' for a gravity/momentum test run.";
        }

        private void BtnBuild_Click(object sender, EventArgs e)
        {
            if (segs.Count < 3) { MessageBox.Show("Add at least 3 track pieces first!", "Coaster Studio"); return; }
            int cost, exc, inten, nau;
            CalcTotals(out cost, out exc, out inten, out nau);
            if (park.Cash < cost) { MessageBox.Show("Not enough cash! Need $" + cost + ", have $" + park.Cash, "Coaster Studio"); return; }

            string cname = txtName.Text.Trim();
            if (string.IsNullOrEmpty(cname)) cname = chNames[selectedChassis] + " Express";
            int recPrice = Math.Min(22, 8 + (exc / 10));

            park.Cash -= cost;
            park.CoastersBuilt++;
            park.AchCoaster = true;
            if (exc >= 90) park.AchThrill = true;

            RideSlot r = park.Plots[targetPlot];
            r.Used = true;
            r.Name = cname;
            r.Type = "COASTER";
            r.IconKey = "COASTER";
            r.Excitement = exc;
            r.Intensity = inten;
            r.Nausea = nau;
            r.TicketPrice = recPrice;
            r.Upkeep = chUpk[selectedChassis];
            r.Reliability = 93;
            r.Broken = false;
            r.Open = true;
            r.Level = 1;
            r.Riders = 0;
            r.Revenue = 0;
            r.CoasterSegments = new List<int>(segs);

            park.EventMsg = "Grand Opening: " + cname + " opened on Plot " + (targetPlot + 1) + " ($" + recPrice + "/ride)!";
            park.CalcStats();
            this.DialogResult = DialogResult.OK;
            this.Close();
        }

        private List<TrackNode> BuildTrackPath(int w, int h, List<RectangleF> tunnels, List<RectangleF> splashes)
        {
            List<TrackNode> path = new List<TrackNode>();
            float baseY = h - 50f;
            float curX = 28f, curY = baseY;
            float stepW = segs.Count > 0 ? Math.Min(70f, (w - 80f) / Math.Max(1, segs.Count)) : 60f;
            path.Add(new TrackNode { X = curX, Y = curY, Mode = 0 });

            Action<float, float, int> add = (x, y, mode) =>
            {
                y = Math.Max(44f, Math.Min(baseY, y));
                path.Add(new TrackNode { X = x, Y = y, Mode = mode });
            };

            foreach (int s in segs)
            {
                if (s == 1) { curX += stepW; curY = Math.Max(46f, curY - 58f); add(curX, curY, 1); }
                else if (s == 2) { curX += stepW; curY = Math.Min(baseY, curY + 75f); add(curX, curY, 0); }
                else if (s == 3)
                {
                    add(curX + stepW * 0.5f, curY - 40f, 0);
                    curX += stepW; add(curX, curY, 0);
                }
                else if (s == 4)
                {
                    float lcx = curX + stepW * 0.5f, lcy = curY - 26f;
                    for (int k = 0; k < 32; k++)
                    {
                        double a = Math.PI / 2.0 + k * Math.PI * 2.0 / 32.0;
                        add(lcx + (float)Math.Cos(a) * 24f, lcy + (float)Math.Sin(a) * 24f, 0);
                    }
                    curX += stepW; add(curX, curY, 0);
                }
                else if (s == 5)
                {
                    add(curX + stepW * 0.35f, curY - 22f, 0);
                    add(curX + stepW * 0.65f, curY + 18f, 0);
                    curX += stepW; add(curX, curY, 0);
                }
                else if (s == 6)
                {
                    add(curX + stepW * 0.5f, curY + 14f, 0);
                    curX += stepW; add(curX, curY, 0);
                }
                else if (s == 7)
                {
                    if (tunnels != null) tunnels.Add(new RectangleF(curX + 4f, Math.Max(44f, curY - 18f), stepW - 8f, 28f));
                    curX += stepW; add(curX, curY, 0);
                }
                else if (s == 8)
                {
                    if (splashes != null) splashes.Add(new RectangleF(curX + 2f, h - 38f, stepW - 4f, 14f));
                    curX += stepW; curY = h - 46f; add(curX, curY, 0);
                }
                else if (s == 9) { curX += stepW; add(curX, curY, 3); }
                else if (s == 10)
                {
                    add(curX + stepW * 0.5f, curY - 46f, 0);
                    curX += stepW; add(curX, curY, 0);
                }
                else if (s == 11)
                {
                    add(curX + stepW * 0.40f, curY + 18f, 0);
                    add(curX + stepW * 0.75f, curY + 48f, 0);
                    curX += stepW; curY = Math.Min(baseY, curY + 62f); add(curX, curY, 0);
                }
                else if (s == 12)
                {
                    float sy = curY;
                    add(curX + stepW * 0.30f, sy - 34f, 0);
                    add(curX + stepW * 0.62f, sy - 30f, 0);
                    add(curX + stepW * 0.55f, sy + 6f, 0);
                    add(curX + stepW * 0.18f, sy + 16f, 0);
                    add(curX + stepW * 0.30f, sy + 40f, 0);
                    add(curX + stepW * 0.72f, sy + 46f, 0);
                    curX += stepW; curY = Math.Min(baseY, sy + 30f); add(curX, curY, 0);
                }
                else if (s == 13)
                {
                    curX += stepW; curY = Math.Max(46f, curY - 8f); add(curX, curY, 2);
                }
                else { curX += stepW; add(curX, curY, 0); }
            }

            float dist = 0f;
            for (int i = 0; i < path.Count; i++)
            {
                if (i > 0)
                {
                    float dx = path[i].X - path[i - 1].X;
                    float dy = path[i].Y - path[i - 1].Y;
                    dist += (float)Math.Sqrt(dx * dx + dy * dy);
                }
                path[i].Dist = dist;
            }
            return path;
        }

        private void Canvas_Paint(object sender, PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            int w = canvas.Width, h = canvas.Height;

            using (LinearGradientBrush sky = new LinearGradientBrush(new Rectangle(0, 0, w, h), Color.FromArgb(18, 24, 42), Color.FromArgb(30, 52, 74), 90f))
                g.FillRectangle(sky, 0, 0, w, h);

            // Ground & Blueprint Grid
            using (Pen grid = new Pen(Color.FromArgb(35, 255, 255, 255), 1))
            {
                for (int x = 0; x < w; x += 32) g.DrawLine(grid, x, 0, x, h - 30);
                for (int y = 0; y < h - 30; y += 32) g.DrawLine(grid, 0, y, w, y);
            }
            using (SolidBrush ground = new SolidBrush(Color.FromArgb(44, 110, 62)))
                g.FillRectangle(ground, 0, h - 34, w, 34);

            List<RectangleF> tunnels = new List<RectangleF>();
            List<RectangleF> splashes = new List<RectangleF>();
            List<TrackNode> path = BuildTrackPath(w, h, tunnels, splashes);

            // Supports
            using (Pen sup = new Pen(Color.FromArgb(140, 150, 165), 2f))
            {
                for (int i = 0; i < path.Count; i += 2)
                    g.DrawLine(sup, path[i].X, path[i].Y, path[i].X, h - 34);
            }

            // Splashes & Tunnels
            using (SolidBrush water = new SolidBrush(Color.FromArgb(70, 175, 240)))
                foreach (var sp in splashes) g.FillRectangle(water, sp);
            using (SolidBrush tun = new SolidBrush(Color.FromArgb(65, 65, 78)))
                foreach (var tn in tunnels) g.FillRectangle(tun, tn);

            // Station platform
            using (SolidBrush st = new SolidBrush(Color.FromArgb(180, 65, 60)))
                g.FillRectangle(st, 10, h - 60, 26, 26);

            // Track Rail
            Color railCol = chCols[selectedChassis];
            using (Pen rail = new Pen(railCol, 4.5f))
            {
                if (path.Count >= 2)
                {
                    List<PointF> pts = new List<PointF>();
                    foreach (TrackNode n in path) pts.Add(new PointF(n.X, n.Y));
                    g.DrawLines(rail, pts.ToArray());
                }
            }

            // Launch Track Chevrons
            using (Pen chev = new Pen(Color.FromArgb(255, 225, 90), 2.5f))
            {
                for (int i = 0; i < path.Count - 1; i++)
                {
                    if (path[i + 1].Mode != 2) continue;
                    float mx = (path[i].X + path[i + 1].X) / 2f;
                    float my = (path[i].Y + path[i + 1].Y) / 2f;
                    g.DrawLine(chev, mx - 7, my - 7, mx + 2, my);
                    g.DrawLine(chev, mx + 2, my, mx - 7, my + 7);
                }
            }

            // Test Train (gravity/momentum simulation position)
            if (testing && path.Count >= 2)
            {
                float total = path[path.Count - 1].Dist;
                float d = Math.Min(trainDist, total);
                int idx = 0;
                while (idx < path.Count - 2 && path[idx + 1].Dist < d) idx++;
                TrackNode a = path[idx], b = path[idx + 1];
                float segLen = Math.Max(0.001f, b.Dist - a.Dist);
                float t = Math.Max(0f, Math.Min(1f, (d - a.Dist) / segLen));
                float tx = a.X + (b.X - a.X) * t;
                float ty = a.Y + (b.Y - a.Y) * t;
                using (SolidBrush car = new SolidBrush(Color.FromArgb(255, 220, 75)))
                {
                    g.FillRectangle(car, tx - 10, ty - 10, 20, 10);
                    g.FillEllipse(Brushes.Black, tx - 7, ty - 3, 5, 5);
                    g.FillEllipse(Brushes.Black, tx + 2, ty - 3, 5, 5);
                }
            }
        }
    }

    public class MainGameForm : Form
    {
        private ParkState park;
        private DoubleBufferedViewport parkCanvas;
        private Timer animTimer, simTimer;
        private float animTick = 0f;
        private List<GuestDot> guestDots = new List<GuestDot>();
        private List<RainDrop> rainDrops = new List<RainDrop>();

        private Rectangle[] plotRects = new Rectangle[10];
        private int hoveredPlot = -1;

        private Label lblHeader, lblStatus, lblGoal, lblNews, lblThoughts;
        private Panel sidePanel;
        private TabControl tabs;
        private Label lblFinanceLedger, lblStaffInfo, lblResearchInfo, lblGuestInfo, lblAchInfo;
        private Button btnSpeed0, btnSpeed1, btnSpeed3;
        private int simSpeed = 0; // 0=Paused, 1=Normal, 3=Fast
        private bool shownWin = false;

        public MainGameForm(string savePath)
        {
            park = new ParkState(savePath);
            this.Text = "Cindercrest Springs 2D (Graphical Edition)";
            this.Size = new Size(1080, 680);
            this.StartPosition = FormStartPosition.CenterScreen;
            this.MinimumSize = new Size(1040, 650);
            this.BackColor = Color.FromArgb(20, 22, 28);
            this.ForeColor = Color.White;

            BuildUI();
            InitVisualEntities();

            this.Shown += (s, e) => ShowStartupMenu();
        }

        private void ShowStartupMenu()
        {
            using (Form dlg = new Form())
            {
                dlg.Text = "Cindercrest Springs - Select Park";
                dlg.Size = new Size(470, 390);
                dlg.StartPosition = FormStartPosition.CenterParent;
                dlg.FormBorderStyle = FormBorderStyle.FixedDialog;
                dlg.MaximizeBox = false;
                dlg.MinimizeBox = false;
                dlg.BackColor = Color.FromArgb(24, 26, 32);
                dlg.ForeColor = Color.White;

                Label t = new Label { Text = "CINDERCREST SPRINGS", Font = new Font("Segoe UI", 16f, FontStyle.Bold), ForeColor = Color.FromArgb(72, 185, 155), Location = new Point(24, 16), AutoSize = true };
                dlg.Controls.Add(t);
                Label sub = new Label { Text = "Choose a scenario to start building your graphical theme park:", Font = new Font("Segoe UI", 9.5f), ForeColor = Color.Silver, Location = new Point(26, 48), AutoSize = true };
                dlg.Controls.Add(sub);

                string[] labels = {
                    "1. Cindercrest Springs  ($10,000 | Goal: 350 Guests, 700 Rating by Day 30)",
                    "2. Sunscorch Gulch      ($14,000 | Desert Heat | 500 Guests, 750 Rating)",
                    "3. Willowmere Lagoon    ($12,500 | Lakeside Scenery | 600 Guests, 800 Rating)",
                    "4. Endless Midway       ($50,000 | Free Play, No Deadline)"
                };
                for (int i = 0; i < 4; i++)
                {
                    int sid = i + 1;
                    Button b = new Button { Text = labels[i], Location = new Point(26, 82 + i * 48), Size = new Size(402, 40), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(40, 44, 56), ForeColor = Color.White, TextAlign = ContentAlignment.MiddleLeft, Font = new Font("Segoe UI", 9f, FontStyle.Bold) };
                    b.FlatAppearance.BorderColor = Color.FromArgb(72, 185, 155);
                    b.Click += (s, e) => { park.InitScenario(sid); shownWin = false; dlg.DialogResult = DialogResult.OK; dlg.Close(); };
                    dlg.Controls.Add(b);
                }

                Button btnLoad = new Button { Text = "Load Saved Park", Location = new Point(26, 286), Size = new Size(402, 42), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(88, 166, 235), ForeColor = Color.White, Font = new Font("Segoe UI", 10f, FontStyle.Bold) };
                btnLoad.FlatAppearance.BorderSize = 0;
                btnLoad.Enabled = File.Exists(park.SaveFilePath);
                btnLoad.Click += (s, e) => { if (park.Load()) { shownWin = park.ScenWon; dlg.DialogResult = DialogResult.OK; dlg.Close(); } };
                dlg.Controls.Add(btnLoad);

                if (dlg.ShowDialog(this) != DialogResult.OK)
                {
                    park.InitScenario(1);
                }
            }
            RefreshAllUI();
        }

        private void BuildUI()
        {
            Panel topBar = new Panel { Dock = DockStyle.Top, Height = 74, BackColor = Color.FromArgb(28, 31, 40) };
            this.Controls.Add(topBar);

            lblHeader = new Label { Location = new Point(16, 8), Size = new Size(700, 24), Font = new Font("Segoe UI", 12.5f, FontStyle.Bold), ForeColor = Color.FromArgb(72, 185, 155) };
            topBar.Controls.Add(lblHeader);

            lblStatus = new Label { Location = new Point(16, 34), Size = new Size(720, 18), Font = new Font("Segoe UI", 9.5f, FontStyle.Bold), ForeColor = Color.White };
            topBar.Controls.Add(lblStatus);

            lblGoal = new Label { Location = new Point(16, 53), Size = new Size(720, 16), Font = new Font("Segoe UI", 8.5f), ForeColor = Color.FromArgb(180, 190, 210) };
            topBar.Controls.Add(lblGoal);

            btnSpeed0 = new Button { Text = "Pause", Location = new Point(745, 18), Size = new Size(72, 36), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(72, 185, 155), ForeColor = Color.White, Font = new Font("Segoe UI", 9f, FontStyle.Bold) };
            btnSpeed0.FlatAppearance.BorderSize = 0;
            btnSpeed0.Click += (s, e) => SetSpeed(0);
            topBar.Controls.Add(btnSpeed0);

            btnSpeed1 = new Button { Text = "Play 1x", Location = new Point(824, 18), Size = new Size(76, 36), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(46, 50, 62), ForeColor = Color.White, Font = new Font("Segoe UI", 9f, FontStyle.Bold) };
            btnSpeed1.FlatAppearance.BorderSize = 0;
            btnSpeed1.Click += (s, e) => SetSpeed(1);
            topBar.Controls.Add(btnSpeed1);

            btnSpeed3 = new Button { Text = "Fast 3x", Location = new Point(907, 18), Size = new Size(76, 36), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(46, 50, 62), ForeColor = Color.White, Font = new Font("Segoe UI", 9f, FontStyle.Bold) };
            btnSpeed3.FlatAppearance.BorderSize = 0;
            btnSpeed3.Click += (s, e) => SetSpeed(3);
            topBar.Controls.Add(btnSpeed3);

            Button btnStep = new Button { Text = "+1 Day", Location = new Point(990, 18), Size = new Size(68, 36), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(88, 166, 235), ForeColor = Color.White, Font = new Font("Segoe UI", 9f, FontStyle.Bold) };
            btnStep.FlatAppearance.BorderSize = 0;
            btnStep.Click += (s, e) => AdvanceDays(1);
            topBar.Controls.Add(btnStep);

            // Right Side Management Tabs
            sidePanel = new Panel { Dock = DockStyle.Right, Width = 385, BackColor = Color.FromArgb(26, 28, 36), Padding = new Padding(6) };
            this.Controls.Add(sidePanel);

            tabs = new TabControl { Dock = DockStyle.Fill, Font = new Font("Segoe UI", 8.5f, FontStyle.Bold) };
            sidePanel.Controls.Add(tabs);

            BuildTabRides();
            BuildTabStalls();
            BuildTabStaffResearch();
            BuildTabFinance();
            BuildTabParkInfo();

            // Bottom News & Thoughts Strip
            Panel botBar = new Panel { Dock = DockStyle.Bottom, Height = 56, BackColor = Color.FromArgb(28, 31, 40) };
            this.Controls.Add(botBar);

            lblNews = new Label { Location = new Point(14, 7), Size = new Size(640, 20), Font = new Font("Segoe UI", 9f, FontStyle.Bold), ForeColor = Color.FromArgb(245, 205, 95) };
            botBar.Controls.Add(lblNews);

            lblThoughts = new Label { Location = new Point(14, 29), Size = new Size(640, 20), Font = new Font("Segoe UI", 8.5f), ForeColor = Color.FromArgb(190, 210, 230) };
            botBar.Controls.Add(lblThoughts);

            // Center 2D Graphical Park Viewport
            parkCanvas = new DoubleBufferedViewport { Dock = DockStyle.Fill, BackColor = Color.FromArgb(40, 110, 55) };
            parkCanvas.Paint += ParkCanvas_Paint;
            parkCanvas.MouseMove += ParkCanvas_MouseMove;
            parkCanvas.MouseClick += ParkCanvas_MouseClick;
            this.Controls.Add(parkCanvas);
            parkCanvas.BringToFront();

            // Layout 10 clickable plot coordinates inside viewport
            for (int i = 0; i < 10; i++)
            {
                int col = i % 5;
                int row = i / 5;
                plotRects[i] = new Rectangle(24 + col * 128, 65 + row * 195, 112, 112);
            }

            animTimer = new Timer { Interval = 40 };
            animTimer.Tick += AnimTimer_Tick;
            animTimer.Start();

            simTimer = new Timer { Interval = 2400 };
            simTimer.Tick += (s, e) => { if (simSpeed > 0) AdvanceDays(simSpeed); };
            simTimer.Start();

            this.FormClosed += (s, e) => { animTimer.Stop(); animTimer.Dispose(); simTimer.Stop(); simTimer.Dispose(); };
        }

        private void SetSpeed(int spd)
        {
            simSpeed = spd;
            btnSpeed0.BackColor = spd == 0 ? Color.FromArgb(72, 185, 155) : Color.FromArgb(46, 50, 62);
            btnSpeed1.BackColor = spd == 1 ? Color.FromArgb(72, 185, 155) : Color.FromArgb(46, 50, 62);
            btnSpeed3.BackColor = spd == 3 ? Color.FromArgb(72, 185, 155) : Color.FromArgb(46, 50, 62);
        }

        private void BuildTabRides()
        {
            TabPage tp = new TabPage("Rides") { BackColor = Color.FromArgb(26, 28, 36), AutoScroll = true };
            tabs.TabPages.Add(tp);

            Button btnCoaster = new Button { Text = "OPEN COASTER STUDIO (Custom Roller Coaster)", Location = new Point(8, 8), Size = new Size(340, 38), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(235, 115, 98), ForeColor = Color.White, Font = new Font("Segoe UI", 9.5f, FontStyle.Bold) };
            btnCoaster.FlatAppearance.BorderSize = 0;
            btnCoaster.Click += (s, e) => OpenCoasterForFirstFree();
            tp.Controls.Add(btnCoaster);

            string[] names = { "Classic Carousel", "Ferris Wheel", "Bumper Cars", "Haunted Mansion", "Pirate Ship", "Log Flume", "Mega Water Slide", "Space Drop Tower", "Cyber Go-Karts", "VR Motion Sim", "Sky Slinger", "Vortex Rotor", "Flying Carpet" };
            string[] types = { "FLAT", "GENTLE", "FLAT", "GENTLE", "THRILL", "WATER", "WATER", "THRILL", "FLAT", "FLAT", "THRILL", "THRILL", "THRILL" };
            string[] icons = { "CAROUSEL", "FERRIS", "BUMPER", "HAUNTED", "PIRATE", "FLUME", "SLIDE", "DROP", "KARTS", "VR", "SWING", "ROTOR", "CARPET" };
            int[] costs = { 1200, 1800, 2200, 2800, 3400, 4500, 5200, 6500, 7400, 8800, 7000, 8200, 9600 };
            int[] excs = { 32, 45, 52, 62, 68, 76, 82, 88, 92, 96, 90, 94, 98 };
            int[] ints = { 12, 18, 35, 40, 58, 52, 60, 82, 68, 75, 70, 66, 78 };
            int[] naus = { 8, 12, 18, 22, 42, 30, 34, 50, 28, 48, 44, 40, 50 };
            int[] prcs = { 4, 5, 5, 6, 7, 8, 9, 10, 11, 12, 10, 11, 12 };
            int[] upks = { 35, 45, 55, 65, 75, 95, 110, 130, 145, 160, 140, 160, 180 };

            for (int i = 0; i < names.Length; i++)
            {
                int idx = i;
                Button b = new Button
                {
                    Text = string.Format("{0}  (${1:N0})  |  Exc:{2}  Upk:${3}/d", names[i], costs[i], excs[i], upks[i]),
                    Location = new Point(8, 54 + i * 40),
                    Size = new Size(340, 34),
                    FlatStyle = FlatStyle.Flat,
                    BackColor = Color.FromArgb(40, 44, 56),
                    ForeColor = Color.White,
                    TextAlign = ContentAlignment.MiddleLeft,
                    Font = new Font("Segoe UI", 8.5f, FontStyle.Bold)
                };
                b.FlatAppearance.BorderColor = Color.FromArgb(65, 70, 88);
                b.Click += (s, e) => TryBuildFlatRide(idx, names[idx], types[idx], icons[idx], excs[idx], ints[idx], naus[idx], prcs[idx], upks[idx], costs[idx]);
                tp.Controls.Add(b);
            }
        }

        private void BuildTabStalls()
        {
            TabPage tp = new TabPage("Stalls & Scenery") { BackColor = Color.FromArgb(26, 28, 36) };
            tabs.TabPages.Add(tp);

            string[] names = { "Burger Stand ($450)", "Golden Fries ($380)", "Lemonade / Soda ($400)", "Ice Cream Parlor ($520)", "Souvenir & Rain ($650)", "Restroom Block ($300)" };
            int[] costs = { 450, 380, 400, 520, 650, 300 };
            for (int i = 0; i < 6; i++)
            {
                int id = i;
                Button b = new Button { Text = "+ Build " + names[i], Location = new Point(10, 12 + i * 42), Size = new Size(340, 36), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(42, 46, 58), ForeColor = Color.White, Font = new Font("Segoe UI", 9f, FontStyle.Bold), TextAlign = ContentAlignment.MiddleLeft };
                b.FlatAppearance.BorderColor = Color.FromArgb(88, 166, 235);
                b.Click += (s, e) => BuildStall(id, costs[id]);
                tp.Controls.Add(b);
            }

            Label lblSc = new Label { Text = "SCENERY & PATH ENHANCEMENTS:", Location = new Point(10, 274), AutoSize = true, Font = new Font("Segoe UI", 9f, FontStyle.Bold), ForeColor = Color.FromArgb(72, 185, 155) };
            tp.Controls.Add(lblSc);

            string[] scNames = { "Flower Garden & Lamps ($250 | +6 pts)", "Marble Plaza Fountain ($600 | +15 pts)", "Animatronic Dragon ($1,400 | +35 pts)" };
            int[] scCost = { 250, 600, 1400 };
            int[] scPts = { 6, 15, 35 };
            for (int i = 0; i < 3; i++)
            {
                int id = i;
                Button b = new Button { Text = "+ " + scNames[i], Location = new Point(10, 300 + i * 42), Size = new Size(340, 36), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(36, 52, 46), ForeColor = Color.White, Font = new Font("Segoe UI", 8.5f, FontStyle.Bold), TextAlign = ContentAlignment.MiddleLeft };
                b.FlatAppearance.BorderColor = Color.FromArgb(72, 185, 155);
                b.Click += (s, e) =>
                {
                    if (park.Cash < scCost[id]) { MessageBox.Show("Need $" + scCost[id], "Scenery"); return; }
                    park.Cash -= scCost[id];
                    park.SceneryCount++;
                    park.SceneryPts += scPts[id];
                    if (id == 1) park.Litter = Math.Max(0, park.Litter - 5);
                    park.EventMsg = "Added new park scenery (+15 Max Guests)!";
                    RefreshAllUI();
                };
                tp.Controls.Add(b);
            }
        }

        private void BuildTabStaffResearch()
        {
            TabPage tp = new TabPage("Staff & R&D") { BackColor = Color.FromArgb(26, 28, 36) };
            tabs.TabPages.Add(tp);

            lblStaffInfo = new Label { Location = new Point(10, 10), Size = new Size(340, 82), Font = new Font("Segoe UI", 9f), ForeColor = Color.White };
            tp.Controls.Add(lblStaffInfo);

            string[] roles = { "Handyman ($45/d)", "Mechanic ($65/d)", "Security ($50/d)", "Entertainer ($40/d)" };
            for (int i = 0; i < 4; i++)
            {
                int r = i;
                Button hire = new Button { Text = "+ Hire " + roles[i], Location = new Point(10, 100 + i * 40), Size = new Size(215, 34), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(40, 62, 54), ForeColor = Color.White, Font = new Font("Segoe UI", 8.5f, FontStyle.Bold) };
                hire.FlatAppearance.BorderSize = 0;
                hire.Click += (s, e) => { AdjustStaff(r, 1); };
                tp.Controls.Add(hire);

                Button fire = new Button { Text = "- Fire", Location = new Point(232, 100 + i * 40), Size = new Size(118, 34), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(72, 44, 48), ForeColor = Color.White, Font = new Font("Segoe UI", 8.5f, FontStyle.Bold) };
                fire.FlatAppearance.BorderSize = 0;
                fire.Click += (s, e) => { AdjustStaff(r, -1); };
                tp.Controls.Add(fire);
            }

            lblResearchInfo = new Label { Location = new Point(10, 272), Size = new Size(340, 120), Font = new Font("Segoe UI", 8.5f), ForeColor = Color.FromArgb(190, 215, 240) };
            tp.Controls.Add(lblResearchInfo);

            string[] rdLbls = { "None ($0)", "Low ($75)", "Norm ($160)", "High ($300)" };
            for (int i = 0; i < 4; i++)
            {
                int lvl = i;
                Button b = new Button { Text = rdLbls[i], Location = new Point(10 + i * 86, 400), Size = new Size(82, 34), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(44, 48, 62), ForeColor = Color.White, Font = new Font("Segoe UI", 8f, FontStyle.Bold) };
                b.FlatAppearance.BorderColor = Color.FromArgb(88, 166, 235);
                b.Click += (s, e) => { park.RdLevel = lvl; RefreshAllUI(); };
                tp.Controls.Add(b);
            }
        }

        private void BuildTabFinance()
        {
            TabPage tp = new TabPage("Finance") { BackColor = Color.FromArgb(26, 28, 36) };
            tabs.TabPages.Add(tp);

            lblFinanceLedger = new Label { Location = new Point(10, 10), Size = new Size(340, 155), Font = new Font("Consolas", 9f), ForeColor = Color.White };
            tp.Controls.Add(lblFinanceLedger);

            Button bFeeUp = new Button { Text = "Entry Fee +$5", Location = new Point(10, 175), Size = new Size(165, 34), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(42, 48, 60), ForeColor = Color.White, Font = new Font("Segoe UI", 9f, FontStyle.Bold) };
            bFeeUp.Click += (s, e) => { park.EntryFee = Math.Min(80, park.EntryFee + 5); RefreshAllUI(); };
            tp.Controls.Add(bFeeUp);

            Button bFeeDn = new Button { Text = "Entry Fee -$5", Location = new Point(185, 175), Size = new Size(165, 34), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(42, 48, 60), ForeColor = Color.White, Font = new Font("Segoe UI", 9f, FontStyle.Bold) };
            bFeeDn.Click += (s, e) => { park.EntryFee = Math.Max(0, park.EntryFee - 5); RefreshAllUI(); };
            tp.Controls.Add(bFeeDn);

            Button bLoanGet = new Button { Text = "Borrow +$2,500", Location = new Point(10, 218), Size = new Size(165, 34), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(55, 65, 45), ForeColor = Color.White, Font = new Font("Segoe UI", 9f, FontStyle.Bold) };
            bLoanGet.Click += (s, e) => { if (park.Loan + 2500 <= park.MaxLoan) { park.Loan += 2500; park.Cash += 2500; RefreshAllUI(); } else MessageBox.Show("Max loan $25,000 reached."); };
            tp.Controls.Add(bLoanGet);

            Button bLoanPay = new Button { Text = "Repay -$2,500", Location = new Point(185, 218), Size = new Size(165, 34), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(75, 48, 48), ForeColor = Color.White, Font = new Font("Segoe UI", 9f, FontStyle.Bold) };
            bLoanPay.Click += (s, e) => { int pay = Math.Min(2500, park.Loan); if (pay > 0 && park.Cash >= pay) { park.Loan -= pay; park.Cash -= pay; RefreshAllUI(); } };
            tp.Controls.Add(bLoanPay);

            Button bMktTv = new Button { Text = "TV Ad Campaign ($900 / 5 Days)", Location = new Point(10, 272), Size = new Size(340, 36), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(88, 166, 235), ForeColor = Color.White, Font = new Font("Segoe UI", 9f, FontStyle.Bold) };
            bMktTv.FlatAppearance.BorderSize = 0;
            bMktTv.Click += (s, e) => { if (park.Cash >= 900) { park.Cash -= 900; park.MktName = "Local TV Ad"; park.MktDays = 5; park.MktBonus = 14; RefreshAllUI(); } else MessageBox.Show("Need $900."); };
            tp.Controls.Add(bMktTv);

            Button bMktViral = new Button { Text = "Viral Coaster Campaign ($1,600 / 7 Days)", Location = new Point(10, 316), Size = new Size(340, 36), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(160, 130, 225), ForeColor = Color.White, Font = new Font("Segoe UI", 9f, FontStyle.Bold) };
            bMktViral.FlatAppearance.BorderSize = 0;
            bMktViral.Click += (s, e) => { if (park.Cash >= 1600) { park.Cash -= 1600; park.MktName = "Viral Coaster Ad"; park.MktDays = 7; park.MktBonus = 24; RefreshAllUI(); } else MessageBox.Show("Need $1,600."); };
            tp.Controls.Add(bMktViral);
        }

        private void BuildTabParkInfo()
        {
            TabPage tp = new TabPage("Park & Save") { BackColor = Color.FromArgb(26, 28, 36) };
            tabs.TabPages.Add(tp);

            lblGuestInfo = new Label { Location = new Point(10, 10), Size = new Size(340, 125), Font = new Font("Segoe UI", 8.5f), ForeColor = Color.White };
            tp.Controls.Add(lblGuestInfo);

            lblAchInfo = new Label { Location = new Point(10, 140), Size = new Size(340, 175), Font = new Font("Segoe UI", 8.5f), ForeColor = Color.FromArgb(245, 205, 95) };
            tp.Controls.Add(lblAchInfo);

            Button bSave = new Button { Text = "Save Park", Location = new Point(10, 325), Size = new Size(165, 36), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(72, 185, 155), ForeColor = Color.White, Font = new Font("Segoe UI", 9.5f, FontStyle.Bold) };
            bSave.FlatAppearance.BorderSize = 0;
            bSave.Click += (s, e) => { park.Save(); park.EventMsg = "Park saved!"; RefreshAllUI(); };
            tp.Controls.Add(bSave);

            Button bLoad = new Button { Text = "Load Park", Location = new Point(185, 325), Size = new Size(165, 36), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(88, 166, 235), ForeColor = Color.White, Font = new Font("Segoe UI", 9.5f, FontStyle.Bold) };
            bLoad.FlatAppearance.BorderSize = 0;
            bLoad.Click += (s, e) => { if (park.Load()) { shownWin = park.ScenWon; RefreshAllUI(); } else MessageBox.Show("No saved park found."); };
            tp.Controls.Add(bLoad);

            Button bNew = new Button { Text = "New Scenario / Main Menu", Location = new Point(10, 370), Size = new Size(340, 36), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(55, 58, 72), ForeColor = Color.White, Font = new Font("Segoe UI", 9f, FontStyle.Bold) };
            bNew.FlatAppearance.BorderSize = 0;
            bNew.Click += (s, e) => { SetSpeed(0); ShowStartupMenu(); };
            tp.Controls.Add(bNew);
        }

        private void InitVisualEntities()
        {
            Random r = park.Rng;
            Color[] shirts = { Color.Crimson, Color.Gold, Color.DeepSkyBlue, Color.HotPink, Color.Orange, Color.LimeGreen, Color.Violet };
            for (int i = 0; i < 40; i++)
            {
                guestDots.Add(new GuestDot
                {
                    X = 40 + r.Next(560),
                    Y = r.Next(2) == 0 ? 195 + r.Next(25) : 390 + r.Next(25),
                    VX = (r.Next(2) == 0 ? 1 : -1) * (0.7f + (float)r.NextDouble() * 0.9f),
                    VY = ((float)r.NextDouble() - 0.5f) * 0.25f,
                    Shirt = shirts[r.Next(shirts.Length)]
                });
            }
            for (int i = 0; i < 55; i++)
                rainDrops.Add(new RainDrop { X = r.Next(700), Y = r.Next(500), Speed = 6f + r.Next(6) });
        }

        private void AnimTimer_Tick(object sender, EventArgs e)
        {
            animTick += 0.08f;
            int visibleGuests = Math.Min(guestDots.Count, Math.Max(4, park.Guests / 12));
            for (int i = 0; i < visibleGuests; i++)
            {
                GuestDot g = guestDots[i];
                g.X += g.VX;
                g.Y += g.VY;
                if (g.X < 25 || g.X > 640) g.VX = -g.VX;
                if (g.Y < 185 || g.Y > 435) g.VY = -g.VY;
            }
            if (park.Weather == "Rainy" || park.Weather == "Storm")
            {
                foreach (var rd in rainDrops)
                {
                    rd.Y += rd.Speed;
                    rd.X -= 1.2f;
                    if (rd.Y > 520) { rd.Y = 0; rd.X = park.Rng.Next(700); }
                }
            }
            parkCanvas.Invalidate();
        }

        private void AdvanceDays(int count)
        {
            for (int i = 0; i < count; i++)
            {
                park.SimulateOneDay();
                if (park.GameLost) break;
            }
            RefreshAllUI();
            if (park.GameLost)
            {
                SetSpeed(0);
                MessageBox.Show("Your park (" + park.ParkName + ") closed on Day " + park.Day + "!\nCash: $" + park.Cash + " | Rating: " + park.Rating, "Park Closed");
                ShowStartupMenu();
            }
            else if (park.ScenWon && !shownWin)
            {
                shownWin = true;
                SetSpeed(0);
                if (MessageBox.Show("SCENARIO COMPLETE!\nYou beat " + park.ParkName + " on Day " + park.Day + "!\n\nContinue playing in Endless Mode?", "Victory!", MessageBoxButtons.YesNo, MessageBoxIcon.Information) == DialogResult.Yes)
                    park.GoalDays = 0;
                else
                    ShowStartupMenu();
                RefreshAllUI();
            }
        }

        private int FindFreePlot()
        {
            for (int i = 0; i < 10; i++) if (!park.Plots[i].Used) return i;
            return -1;
        }

        private void OpenCoasterForFirstFree(int preferredPlot = -1)
        {
            int slot = preferredPlot >= 0 ? preferredPlot : FindFreePlot();
            if (slot < 0) { MessageBox.Show("All 10 plots are full! Click an existing ride on the map to demolish it.", "Park Full"); return; }
            using (CoasterStudioForm cs = new CoasterStudioForm(park, slot))
            {
                if (cs.ShowDialog(this) == DialogResult.OK) RefreshAllUI();
            }
        }

        private void TryBuildFlatRide(int idx, string name, string type, string icon, int exc, int inten, int nau, int prc, int upk, int cost, int preferredPlot = -1)
        {
            if (idx == 6 && !park.UnlockSlide) { MessageBox.Show("Unlock Mega Water Slide via R&D first!"); return; }
            if (idx == 7 && !park.UnlockDrop) { MessageBox.Show("Unlock Space Drop Tower via R&D first!"); return; }
            if (idx == 8 && !park.UnlockKarts) { MessageBox.Show("Unlock Cyber Go-Karts via R&D first!"); return; }
            if (idx == 9 && !park.UnlockVR) { MessageBox.Show("Unlock VR Motion Simulator via R&D first!"); return; }
            if (idx == 10 && !park.UnlockSwing) { MessageBox.Show("Unlock Sky Slinger via R&D first!"); return; }
            if (idx == 11 && !park.UnlockRotor) { MessageBox.Show("Unlock Vortex Rotor via R&D first!"); return; }
            if (idx == 12 && !park.UnlockCarpet) { MessageBox.Show("Unlock Flying Carpet via R&D first!"); return; }
            if (park.Cash < cost) { MessageBox.Show("Not enough cash! Need $" + cost + "."); return; }

            int slot = preferredPlot >= 0 ? preferredPlot : FindFreePlot();
            if (slot < 0) { MessageBox.Show("All 10 plots are full! Click a ride on the map to manage or demolish it."); return; }

            park.Cash -= cost;
            park.Plots[slot] = new RideSlot
            {
                Used = true, Name = name, Type = type, IconKey = icon,
                Excitement = exc, Intensity = inten, Nausea = nau,
                TicketPrice = prc, Upkeep = upk, Reliability = 94, Open = true, Level = 1
            };
            park.EventMsg = "Constructed " + name + " on Plot " + (slot + 1) + "!";
            RefreshAllUI();
        }

        private void BuildStall(int id, int cost)
        {
            if (park.Cash < cost) { MessageBox.Show("Need $" + cost + "."); return; }
            park.Cash -= cost;
            if (id == 0) park.StallBurger++;
            else if (id == 1) park.StallFries++;
            else if (id == 2) park.StallDrink++;
            else if (id == 3) park.StallIceCream++;
            else if (id == 4) park.StallShop++;
            else if (id == 5) park.StallRestroom++;
            park.EventMsg = "Built a new stall on the park plaza!";
            RefreshAllUI();
        }

        private void AdjustStaff(int role, int delta)
        {
            if (role == 0) park.StaffHandy = Math.Max(0, park.StaffHandy + delta);
            else if (role == 1) park.StaffMech = Math.Max(0, park.StaffMech + delta);
            else if (role == 2) park.StaffSec = Math.Max(0, park.StaffSec + delta);
            else if (role == 3) park.StaffEnt = Math.Max(0, park.StaffEnt + delta);
            RefreshAllUI();
        }

        private void ParkCanvas_MouseMove(object sender, MouseEventArgs e)
        {
            int prev = hoveredPlot;
            hoveredPlot = -1;
            for (int i = 0; i < 10; i++)
            {
                if (plotRects[i].Contains(e.Location)) { hoveredPlot = i; break; }
            }
            if (prev != hoveredPlot)
            {
                parkCanvas.Cursor = hoveredPlot >= 0 ? Cursors.Hand : Cursors.Default;
                parkCanvas.Invalidate();
            }
        }

        private void ParkCanvas_MouseClick(object sender, MouseEventArgs e)
        {
            for (int i = 0; i < 10; i++)
            {
                if (plotRects[i].Contains(e.Location))
                {
                    if (!park.Plots[i].Used)
                    {
                        if (MessageBox.Show("Plot " + (i + 1) + " is empty.\nOpen Coaster Studio for Plot " + (i + 1) + "?\n(Click 'No' to pick a Flat Ride from the Rides tab.)", "Empty Plot " + (i + 1), MessageBoxButtons.YesNo) == DialogResult.Yes)
                            OpenCoasterForFirstFree(i);
                        else
                            tabs.SelectedIndex = 0;
                    }
                    else
                    {
                        OpenManageRideDialog(i);
                    }
                    return;
                }
            }
        }

        private void OpenManageRideDialog(int idx)
        {
            RideSlot r = park.Plots[idx];
            using (Form d = new Form())
            {
                d.Text = "Plot " + (idx + 1) + ": " + r.Name;
                d.Size = new Size(360, 340);
                d.StartPosition = FormStartPosition.CenterParent;
                d.FormBorderStyle = FormBorderStyle.FixedDialog;
                d.MaximizeBox = false;
                d.BackColor = Color.FromArgb(24, 26, 32);
                d.ForeColor = Color.White;

                Label info = new Label { Location = new Point(16, 14), Size = new Size(315, 100), Font = new Font("Segoe UI", 9.5f) };
                Action syncInfo = () =>
                {
                    string st = r.Broken ? "BROKEN DOWN" : (r.Open ? "OPEN" : "CLOSED");
                    info.Text = string.Format("{0} ({1})  -  Level {2}/3\nStatus: {3}   |   Ticket: ${4}   |   Upkeep: ${5}/d\nExcitement: {6}  Intensity: {7}  Nausea: {8}\nRiders: {9:N0}   |   Total Revenue: ${10:N0}",
                        r.Name, r.Type, r.Level, st, r.TicketPrice, r.Upkeep, r.Excitement, r.Intensity, r.Nausea, r.Riders, r.Revenue);
                };
                syncInfo();
                d.Controls.Add(info);

                Button bUp = new Button { Text = "Price +$1", Location = new Point(16, 125), Size = new Size(150, 34), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(44, 48, 60), ForeColor = Color.White };
                bUp.Click += (s, e) => { r.TicketPrice = Math.Min(40, r.TicketPrice + 1); syncInfo(); RefreshAllUI(); };
                d.Controls.Add(bUp);

                Button bDn = new Button { Text = "Price -$1", Location = new Point(176, 125), Size = new Size(150, 34), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(44, 48, 60), ForeColor = Color.White };
                bDn.Click += (s, e) => { r.TicketPrice = Math.Max(0, r.TicketPrice - 1); syncInfo(); RefreshAllUI(); };
                d.Controls.Add(bDn);

                Button bTog = new Button { Text = "Toggle Open / Closed", Location = new Point(16, 166), Size = new Size(150, 34), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(88, 166, 235), ForeColor = Color.White };
                bTog.Click += (s, e) => { r.Open = !r.Open; syncInfo(); RefreshAllUI(); };
                d.Controls.Add(bTog);

                Button bRep = new Button { Text = "Repair ($150)", Location = new Point(176, 166), Size = new Size(150, 34), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(215, 160, 65), ForeColor = Color.White };
                bRep.Click += (s, e) => { if (park.Cash >= 150) { park.Cash -= 150; r.Broken = false; r.Reliability = Math.Min(99, r.Reliability + 4); syncInfo(); RefreshAllUI(); } };
                d.Controls.Add(bRep);

                int upgCost = 500 * r.Level;
                Button bUpg = new Button { Text = "Upgrade ($" + upgCost + ")", Location = new Point(16, 208), Size = new Size(310, 34), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(72, 185, 155), ForeColor = Color.White, Font = new Font("Segoe UI", 9f, FontStyle.Bold) };
                bUpg.Click += (s, e) =>
                {
                    if (r.Level >= 3) { MessageBox.Show("Already Max Level 3!"); return; }
                    int c = 500 * r.Level;
                    if (park.Cash < c) { MessageBox.Show("Need $" + c); return; }
                    park.Cash -= c; r.Level++; r.Excitement += 8; r.Reliability = Math.Min(99, r.Reliability + 2);
                    bUpg.Text = "Upgrade ($" + (500 * r.Level) + ")";
                    syncInfo(); RefreshAllUI();
                };
                d.Controls.Add(bUpg);

                int refund = r.Type == "COASTER" ? 2500 : 600;
                Button bDem = new Button { Text = "Demolish Ride (+$" + refund + " scrap)", Location = new Point(16, 250), Size = new Size(310, 34), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(165, 58, 58), ForeColor = Color.White };
                bDem.Click += (s, e) =>
                {
                    if (MessageBox.Show("Demolish " + r.Name + " for +$" + refund + "?", "Confirm", MessageBoxButtons.YesNo) == DialogResult.Yes)
                    {
                        park.Cash += refund;
                        park.Plots[idx] = new RideSlot();
                        RefreshAllUI();
                        d.Close();
                    }
                };
                d.Controls.Add(bDem);

                d.ShowDialog(this);
            }
        }

        private void RefreshAllUI()
        {
            park.CalcStats();
            lblHeader.Text = string.Format("{0}   |   Day {1} (M{2}/Y{3})   |   {4} ({5}F)", park.ParkName, park.Day, park.Month, park.Year, park.Weather, park.TempF);
            lblStatus.Text = string.Format("Cash: ${0:N0}   |   Loan: ${1:N0}   |   Guests: {2}/{3}   |   Rating: {4}/999   |   Happy: {5}%   |   Clean: {6}%",
                park.Cash, park.Loan, park.Guests, park.MaxGuests, park.Rating, park.Happiness, park.Cleanliness);
            lblGoal.Text = park.GoalDays > 0
                ? string.Format("Scenario Goal: {0} Guests & {1} Rating by Day {2}   |   Entry Fee: ${3}   |   Marketing: {4}", park.GoalGuests, park.GoalRating, park.GoalDays, park.EntryFee, park.MktName)
                : string.Format("Mode: Endless Sandbox   |   Entry Fee: ${0}   |   Marketing: {1}", park.EntryFee, park.MktName);

            lblNews.Text = "NEWS: " + park.EventMsg;
            lblThoughts.Text = "GUESTS: \"" + park.Thought1 + "\"  |  \"" + park.Thought2 + "\"";

            lblFinanceLedger.Text = string.Format(
                "YESTERDAY'S LEDGER\n-----------------------------------\n+ Park Entry:    ${0,7:N0}\n+ Ride Tickets:  ${1,7:N0}\n+ Food & Shops:  ${2,7:N0}\n- Ride Upkeep:   ${3,7:N0}\n- Staff Wages:   ${4,7:N0}\n- Loan Interest: ${5,7:N0}\n-----------------------------------\nNet Profit:      ${6,7:N0}\nEntry Fee: ${7} | Loan: ${8:N0}/${9:N0}",
                park.LastTicketInc, park.LastRideInc, park.LastStallInc, park.LastUpkeep, park.LastWages, park.LastInterest, park.LastNet, park.EntryFee, park.Loan, park.MaxLoan);

            int wages = (park.StaffHandy * 45) + (park.StaffMech * 65) + (park.StaffSec * 50) + (park.StaffEnt * 40);
            lblStaffInfo.Text = string.Format("STAFF ROSTER (Wages: ${0}/day)\nHandymen: {1}   |   Mechanics: {2}\nSecurity: {3}   |   Entertainers: {4}",
                wages, park.StaffHandy, park.StaffMech, park.StaffSec, park.StaffEnt);

            string rdName = park.RdLevel == 0 ? "None" : (park.RdLevel == 1 ? "Low ($75/d)" : (park.RdLevel == 2 ? "Normal ($160/d)" : "High ($300/d)"));
            lblResearchInfo.Text = string.Format("R&D LAB: {0}  ({1}% to next unlock)\n[1] Mega Slide: {2}   [2] Drop Tower: {3}\n[3] Go-Karts:   {4}   [4] VR Sim:     {5}\n[5] Giga Coaster: {6}  [6] Sky Slinger: {7}\n[7] Vortex Rotor: {8}  [8] Flying Carpet: {9}",
                rdName, park.RdProg,
                park.UnlockSlide ? "DONE" : "Locked", park.UnlockDrop ? "DONE" : "Locked",
                park.UnlockKarts ? "DONE" : "Locked", park.UnlockVR ? "DONE" : "Locked",
                park.UnlockGiga ? "DONE" : "Locked", park.UnlockSwing ? "DONE" : "Locked",
                park.UnlockRotor ? "DONE" : "Locked", park.UnlockCarpet ? "DONE" : "Locked");

            lblGuestInfo.Text = string.Format("PARK ANALYTICS\nGuests: {0}/{1} (Peak: {2}) | Coasters: {3}\nStalls: {4} Burger, {5} Fries, {6} Drink, {7} IceCream, {8} Shop, {9} Restroom\nScenery Items: {10} ({11} pts) | Litter: {12}%",
                park.Guests, park.MaxGuests, park.PeakGuests, park.CoastersBuilt,
                park.StallBurger, park.StallFries, park.StallDrink, park.StallIceCream, park.StallShop, park.StallRestroom,
                park.SceneryCount, park.SceneryPts, park.Litter);

            lblAchInfo.Text = string.Format("ACHIEVEMENTS\n{0} First Coaster     {1} Scream Machine (90+ Exc)\n{2} Spotless Midway   {3} Packed House (500 Guests)\n{4} Five-Star (900+)  {5} Millionaire ($50k Cash)\n{6} Master Engineer   {7} Scenario Champion",
                park.AchCoaster ? "[X]" : "[ ]", park.AchThrill ? "[X]" : "[ ]",
                park.AchClean ? "[X]" : "[ ]", park.AchCrowd ? "[X]" : "[ ]",
                park.AchFiveStar ? "[X]" : "[ ]", park.AchRich ? "[X]" : "[ ]",
                park.AchResearch ? "[X]" : "[ ]", park.AchScen ? "[X]" : "[ ]");

            parkCanvas.Invalidate();
        }

        private void ParkCanvas_Paint(object sender, PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            int w = parkCanvas.Width, h = parkCanvas.Height;

            // Terrain by Scenario Climate
            Color terrain = park.Climate == 2 ? Color.FromArgb(196, 162, 102) : (park.Climate == 3 ? Color.FromArgb(52, 128, 86) : Color.FromArgb(58, 134, 66));
            using (SolidBrush bg = new SolidBrush(terrain)) g.FillRectangle(bg, 0, 0, w, h);

            if (park.Climate == 3)
            {
                using (SolidBrush lake = new SolidBrush(Color.FromArgb(46, 118, 185)))
                    g.FillEllipse(lake, w - 190, h - 135, 220, 160);
            }

            // Pathways
            using (SolidBrush path = new SolidBrush(Color.FromArgb(182, 176, 162)))
            {
                g.FillRectangle(path, 16, 190, w - 32, 34);
                g.FillRectangle(path, 16, 385, w - 32, 34);
                g.FillRectangle(path, 310, 40, 34, h - 60);
            }

            // Park Entrance Gate
            using (SolidBrush gate = new SolidBrush(Color.FromArgb(155, 58, 52)))
                g.FillRectangle(gate, 290, 8, 74, 24);
            using (Font gf = new Font("Segoe UI", 8f, FontStyle.Bold))
                g.DrawString("ENTRANCE", gf, Brushes.White, 296, 13);

            // Visual Stall Booths on Mid-Plaza
            DrawStallIcons(g);

            // Draw Scenery Trees & Fountains
            for (int i = 0; i < Math.Min(12, park.SceneryCount); i++)
            {
                int tx = 20 + (i * 55) % Math.Max(100, w - 50);
                int ty = (i % 2 == 0) ? 235 : 430;
                using (SolidBrush leaf = new SolidBrush(Color.FromArgb(30, 95, 42)))
                    g.FillEllipse(leaf, tx, ty, 20, 20);
                using (SolidBrush trunk = new SolidBrush(Color.FromArgb(110, 72, 42)))
                    g.FillRectangle(trunk, tx + 8, ty + 18, 4, 8);
            }

            // Draw 10 Ride Plots
            using (Font pf = new Font("Segoe UI", 8f, FontStyle.Bold))
            using (Font sf = new Font("Segoe UI", 7.5f))
            {
                for (int i = 0; i < 10; i++)
                {
                    Rectangle rc = plotRects[i];
                    RideSlot r = park.Plots[i];
                    bool hov = (i == hoveredPlot);

                    Color padCol = r.Used ? Color.FromArgb(36, 40, 50) : Color.FromArgb(46, 98, 52);
                    using (SolidBrush pad = new SolidBrush(padCol)) g.FillRectangle(pad, rc);

                    Color borderCol = hov ? Color.Yellow : (r.Broken ? Color.OrangeRed : (r.Used ? Color.FromArgb(72, 185, 155) : Color.FromArgb(110, 155, 110)));
                    using (Pen bp = new Pen(borderCol, hov ? 3f : 2f)) g.DrawRectangle(bp, rc);

                    if (!r.Used)
                    {
                        g.DrawString("Plot " + (i + 1), pf, Brushes.WhiteSmoke, rc.X + 34, rc.Y + 38);
                        g.DrawString("[Click to Build]", sf, Brushes.LightGreen, rc.X + 16, rc.Y + 56);
                    }
                    else
                    {
                        DrawRideSprite(g, rc, r);
                        string title = r.Name.Length > 14 ? r.Name.Substring(0, 14) : r.Name;
                        g.DrawString(title, pf, Brushes.White, rc.X + 4, rc.Y + 3);
                        string sub = r.Broken ? "BROKEN!" : (r.Open ? "$" + r.TicketPrice + " | Lv" + r.Level : "CLOSED");
                        Brush sb = r.Broken ? Brushes.OrangeRed : (r.Open ? Brushes.LightGreen : Brushes.Silver);
                        g.DrawString(sub, sf, sb, rc.X + 4, rc.Y + rc.Height - 16);
                    }
                }
            }

            // Walking Guests
            int visGuests = Math.Min(guestDots.Count, Math.Max(4, park.Guests / 12));
            for (int i = 0; i < visGuests; i++)
            {
                GuestDot gd = guestDots[i];
                using (SolidBrush gb = new SolidBrush(gd.Shirt))
                    g.FillEllipse(gb, gd.X, gd.Y, 6, 6);
                g.FillEllipse(Brushes.PeachPuff, gd.X + 1, gd.Y - 3, 4, 4);
            }

            // Weather Overlay
            if (park.Weather == "Rainy" || park.Weather == "Storm")
            {
                using (SolidBrush dim = new SolidBrush(Color.FromArgb(park.Weather == "Storm" ? 65 : 35, 10, 20, 45)))
                    g.FillRectangle(dim, 0, 0, w, h);
                using (Pen rp = new Pen(Color.FromArgb(140, 190, 230, 255), 1.5f))
                    foreach (var rd in rainDrops) g.DrawLine(rp, rd.X, rd.Y, rd.X - 3, rd.Y + 9);
            }
        }

        private void DrawStallIcons(Graphics g)
        {
            int sx = 34;
            Action<string, int, Color> drawBooth = (lbl, cnt, col) =>
            {
                if (cnt <= 0) return;
                using (SolidBrush b = new SolidBrush(col)) g.FillRectangle(b, sx, 196, 46, 22);
                g.DrawRectangle(Pens.White, sx, 196, 46, 22);
                using (Font f = new Font("Segoe UI", 6.5f, FontStyle.Bold))
                    g.DrawString(lbl + "x" + cnt, f, Brushes.White, sx + 3, 201);
                sx += 54;
            };
            drawBooth("BG", park.StallBurger, Color.IndianRed);
            drawBooth("FR", park.StallFries, Color.Goldenrod);
            drawBooth("DR", park.StallDrink, Color.DodgerBlue);
            drawBooth("IC", park.StallIceCream, Color.HotPink);
            drawBooth("SH", park.StallShop, Color.MediumPurple);
            drawBooth("WC", park.StallRestroom, Color.Teal);
        }

        private void DrawRideSprite(Graphics g, Rectangle rc, RideSlot r)
        {
            float cx = rc.X + rc.Width / 2f;
            float cy = rc.Y + rc.Height / 2f + 2f;
            float spd = (r.Open && !r.Broken) ? animTick : 0f;

            if (r.Type == "COASTER")
            {
                PointF[] tr = {
                    new PointF(rc.X + 10, cy + 20), new PointF(rc.X + 34, cy - 22),
                    new PointF(cx, cy + 10), new PointF(rc.Right - 30, cy - 26), new PointF(rc.Right - 10, cy + 20)
                };
                using (Pen p = new Pen(Color.FromArgb(235, 115, 98), 3.5f)) g.DrawLines(p, tr);
                using (Pen loopPen = new Pen(Color.FromArgb(88, 166, 235), 2.5f)) g.DrawEllipse(loopPen, cx - 14, cy - 18, 28, 28);
                // Moving coaster car
                float t = (spd * 0.45f) % 1f;
                float cxCar = rc.X + 12 + t * (rc.Width - 26);
                float cyCar = cy - (float)Math.Abs(Math.Sin(t * Math.PI * 2.0)) * 22f + 6f;
                g.FillRectangle(Brushes.Gold, cxCar - 6, cyCar - 4, 12, 7);
            }
            else if (r.IconKey == "FERRIS")
            {
                using (Pen rim = new Pen(Color.FromArgb(88, 166, 235), 3f)) g.DrawEllipse(rim, cx - 26, cy - 26, 52, 52);
                for (int k = 0; k < 6; k++)
                {
                    double a = spd * 0.5 + k * Math.PI / 3.0;
                    float gx = cx + (float)Math.Cos(a) * 26f;
                    float gy = cy + (float)Math.Sin(a) * 26f;
                    g.DrawLine(Pens.LightGray, cx, cy, gx, gy);
                    g.FillEllipse(Brushes.Gold, gx - 4, gy - 4, 8, 8);
                }
            }
            else if (r.IconKey == "CAROUSEL")
            {
                using (SolidBrush roof = new SolidBrush(Color.Crimson)) g.FillPie(roof, cx - 26, cy - 26, 52, 30, 180, 180);
                for (int k = 0; k < 4; k++)
                {
                    float hx = cx + (float)Math.Sin(spd + k * 1.5) * 18f;
                    float hy = cy + 6 + (float)Math.Cos(spd + k * 1.5) * 4f;
                    g.FillEllipse(Brushes.White, hx - 4, hy - 4, 8, 8);
                }
            }
            else if (r.IconKey == "PIRATE")
            {
                float sw = (float)Math.Sin(spd * 1.4) * 22f;
                g.DrawLine(Pens.Silver, cx, cy - 24, cx + sw, cy + 12);
                using (SolidBrush ship = new SolidBrush(Color.SaddleBrown)) g.FillPie(ship, cx + sw - 18, cy + 2, 36, 18, 0, 180);
            }
            else if (r.IconKey == "DROP")
            {
                g.FillRectangle(Brushes.SlateGray, cx - 4, cy - 28, 8, 56);
                float dy = cy - 24 + (float)(0.5 + 0.5 * Math.Sin(spd * 1.8)) * 42f;
                g.FillRectangle(Brushes.OrangeRed, cx - 14, dy, 28, 8);
            }
            else if (r.IconKey == "SWING")
            {
                float pivotY = cy - 24f;
                g.DrawLine(Pens.Silver, cx - 18, cy + 22, cx, pivotY);
                g.DrawLine(Pens.Silver, cx + 18, cy + 22, cx, pivotY);
                double swing = Math.Sin(spd * 1.6) * 0.9;
                float ex = cx + (float)Math.Sin(swing) * 34f;
                float ey = pivotY + (float)Math.Cos(swing) * 34f;
                g.DrawLine(Pens.Gold, cx, pivotY, ex, ey);
                g.FillRectangle(Brushes.OrangeRed, ex - 7, ey - 3, 14, 7);
            }
            else if (r.IconKey == "ROTOR")
            {
                g.DrawEllipse(Pens.Silver, cx - 24, cy - 22, 48, 44);
                g.DrawEllipse(Pens.Gray, cx - 12, cy - 11, 24, 22);
                for (int k = 0; k < 5; k++)
                {
                    double a = spd * 1.8 + k * Math.PI * 2.0 / 5.0;
                    float px = cx + (float)Math.Cos(a) * 18f;
                    float py = cy + (float)Math.Sin(a) * 16f;
                    g.FillEllipse(Brushes.Yellow, px - 3, py - 3, 6, 6);
                }
            }
            else if (r.IconKey == "CARPET")
            {
                using (Pen frame = new Pen(Color.FromArgb(235, 205, 90), 2f))
                {
                    g.DrawLine(frame, cx - 26, cy - 18, cx + 26, cy - 18);
                    g.DrawLine(frame, cx - 22, cy - 18, cx - 22, cy + 16);
                    g.DrawLine(frame, cx + 22, cy - 18, cx + 22, cy + 16);
                }
                float wave = (float)Math.Sin(spd * 2.0) * 5f;
                using (SolidBrush carpet = new SolidBrush(Color.MediumVioletRed))
                {
                    g.FillRectangle(carpet, cx - 24, cy + 2 + wave, 48, 8);
                    g.FillRectangle(carpet, cx - 20, cy + 11 + wave, 40, 5);
                }
                g.FillEllipse(Brushes.White, cx - 14, cy + 2 + wave, 6, 6);
                g.FillEllipse(Brushes.White, cx + 8, cy + 2 + wave, 6, 6);
            }
            else
            {
                Color c = r.Type == "WATER" ? Color.DeepSkyBlue : (r.Type == "THRILL" ? Color.OrangeRed : Color.MediumPurple);
                using (SolidBrush sb = new SolidBrush(c)) g.FillEllipse(sb, cx - 22, cy - 20, 44, 40);
                float ox = cx + (float)Math.Cos(spd * 1.6) * 12f;
                float oy = cy + (float)Math.Sin(spd * 1.6) * 10f;
                g.FillEllipse(Brushes.Yellow, ox - 5, oy - 5, 10, 10);
            }

            if (r.Broken)
            {
                using (SolidBrush br = new SolidBrush(Color.FromArgb(190, 220, 40, 40)))
                    g.FillEllipse(br, cx - 12, cy - 12, 24, 24);
                using (Font bf = new Font("Segoe UI", 12f, FontStyle.Bold))
                    g.DrawString("!", bf, Brushes.White, cx - 5, cy - 11);
            }
        }

        [STAThread]
        public static void Main(string[] args)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            string savePath = args.Length > 0 ? args[0] : Path.Combine(Path.GetTempPath(), "krill_cindercrest_save.ini");
            Application.Run(new MainGameForm(savePath));
        }
    }
}
