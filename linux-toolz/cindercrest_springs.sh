#!/usr/bin/env bash
# DESC: Cindercrest Springs - Graphical 2D theme park simulator with animated rides, walking guests, visual Coaster Studio, 4 original scenarios, flat rides, launch/cutback track pieces, gravity physics test runs, R&D, Staff & Save/Load.
# DESC: Native Linux Python/Tkinter 2D edition with full feature & save-file parity with the Windows version.

# KRiLL launches tools with sudo by default, but GUI apps must not run as root.
# If we were started via sudo, drop back to the real desktop user so Tkinter can open a window.
if [ "$(id -u)" -eq 0 ] && [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != "root" ]; then
    REAL_HOME="$(getent passwd "$SUDO_USER" 2>/dev/null | cut -d: -f6)"
    if [ -n "$REAL_HOME" ] && command -v runuser >/dev/null 2>&1; then
        exec runuser -u "$SUDO_USER" -- env HOME="$REAL_HOME" DISPLAY="${DISPLAY:-:0}" bash "$0" "$@"
    fi
    echo "[WARNING] Running a GUI app as root may fail. Uncheck 'Run as Admin' in KRiLL."
fi

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! command -v python3 >/dev/null 2>&1; then
    echo "[ERROR] Python 3 is required. Install it with: sudo apt install python3 python3-tk"
    exit 1
fi

python3 -c "import tkinter" 2>/dev/null || {
    echo "[ERROR] python3-tk is missing. Install it with: sudo apt install python3-tk"
    exit 1
}

SAVE_PATH="$HOME/.krill_cindercrest_save.ini"
if [ -d "$APP_DIR/../../utility" ]; then
    SAVE_PATH="$APP_DIR/../../utility/cindercrest_save.ini"
elif [ -d "$APP_DIR/../utility" ]; then
    SAVE_PATH="$APP_DIR/../utility/cindercrest_save.ini"
fi

exec python3 - "$SAVE_PATH" <<'PYTHON_EOF'
import math
import os
import random
import sys
import tkinter as tk
from tkinter import messagebox, ttk


class RideSlot:
    def __init__(self):
        self.used = False
        self.name = "Empty Plot"
        self.rtype = "NONE"  # FLAT, GENTLE, THRILL, WATER, COASTER
        self.icon_key = ""
        self.excitement = 0
        self.intensity = 0
        self.nausea = 0
        self.ticket_price = 0
        self.upkeep = 0
        self.reliability = 95
        self.broken = False
        self.is_open = True
        self.level = 1
        self.riders = 0
        self.revenue = 0
        self.coaster_segments = []


class ParkState:
    def __init__(self, save_path):
        self.save_file_path = save_path
        self.scen_id = 1
        self.park_name = "Cindercrest Springs"
        self.climate = 1
        self.day = 1
        self.month = 1
        self.year = 1
        self.cash = 10000
        self.loan = 0
        self.max_loan = 25000
        self.entry_fee = 15
        self.guests = 35
        self.max_guests = 120
        self.peak_guests = 35
        self.rating = 650
        self.happiness = 76
        self.cleanliness = 86
        self.litter = 5
        self.vandalism = 0
        self.scenery_pts = 10
        self.scenery_count = 1

        self.goal_days = 30
        self.goal_guests = 350
        self.goal_rating = 700
        self.scen_won = False
        self.game_lost = False

        self.staff_handy = 1
        self.staff_mech = 1
        self.staff_sec = 0
        self.staff_ent = 0
        self.rd_level = 1
        self.rd_prog = 0
        self.unlock_slide = False
        self.unlock_drop = False
        self.unlock_karts = False
        self.unlock_vr = False
        self.unlock_giga = False
        self.unlock_swing = False
        self.unlock_rotor = False
        self.unlock_carpet = False

        self.mkt_name = "None"
        self.mkt_days = 0
        self.mkt_bonus = 0

        self.stall_burger = 0
        self.stall_fries = 0
        self.stall_drink = 0
        self.stall_icecream = 0
        self.stall_shop = 0
        self.stall_restroom = 0

        self.last_ticket_inc = 0
        self.last_ride_inc = 0
        self.last_stall_inc = 0
        self.last_upkeep = 0
        self.last_wages = 0
        self.last_interest = 0
        self.last_net = 0
        self.total_profit = 0
        self.coasters_built = 0
        self.active_rides = 1
        self.broken_count = 0

        self.ach_coaster = False
        self.ach_thrill = False
        self.ach_clean = False
        self.ach_crowd = False
        self.ach_five_star = False
        self.ach_rich = False
        self.ach_research = False
        self.ach_scen = False

        self.weather = "Sunny"
        self.temp_f = 74
        self.event_msg = "Gates are open! Click any empty plot on the map to build."
        self.thought1 = "This park looks promising!"
        self.thought2 = "I wonder what roller coaster they will build first."

        self.plots = [RideSlot() for _ in range(10)]
        self.rng = random.Random()

    def init_scenario(self, scen_id):
        self.scen_id = scen_id
        self.day = 1
        self.month = 1
        self.year = 1
        self.loan = 0
        self.entry_fee = 15
        self.guests = 35
        self.peak_guests = 35
        self.happiness = 76
        self.cleanliness = 86
        self.litter = 5
        self.vandalism = 0
        self.scenery_pts = 10
        self.scenery_count = 1
        self.staff_handy = 1
        self.staff_mech = 1
        self.staff_sec = 0
        self.staff_ent = 0
        self.rd_level = 1
        self.rd_prog = 0
        self.unlock_slide = self.unlock_drop = self.unlock_karts = self.unlock_vr = self.unlock_giga = False
        self.unlock_swing = self.unlock_rotor = self.unlock_carpet = False
        self.mkt_name = "None"
        self.mkt_days = 0
        self.mkt_bonus = 0
        self.stall_burger = self.stall_fries = self.stall_drink = self.stall_icecream = self.stall_shop = self.stall_restroom = 0
        self.last_ticket_inc = self.last_ride_inc = self.last_stall_inc = self.last_upkeep = 0
        self.last_wages = self.last_interest = self.last_net = self.total_profit = 0
        self.coasters_built = 0
        self.scen_won = False
        self.game_lost = False
        self.ach_coaster = self.ach_thrill = self.ach_clean = self.ach_crowd = False
        self.ach_five_star = self.ach_rich = self.ach_research = self.ach_scen = False
        self.weather = "Sunny"
        self.temp_f = 74
        self.event_msg = "Gates are open! Click any empty plot on the map to build."
        self.thought1 = "This park looks promising!"
        self.thought2 = "I wonder what roller coaster they will build first."

        self.plots = [RideSlot() for _ in range(10)]

        if scen_id == 1:
            self.park_name = "Cindercrest Springs"
            self.cash = 10000
            self.goal_days = 30
            self.goal_guests = 350
            self.goal_rating = 700
            self.climate = 1
        elif scen_id == 2:
            self.park_name = "Sunscorch Gulch"
            self.cash = 14000
            self.goal_days = 40
            self.goal_guests = 500
            self.goal_rating = 750
            self.climate = 2
            self.temp_f = 92
        elif scen_id == 3:
            self.park_name = "Willowmere Lagoon"
            self.cash = 12500
            self.goal_days = 45
            self.goal_guests = 600
            self.goal_rating = 800
            self.climate = 3
            self.scenery_pts = 25
        else:
            self.park_name = "Cindercrest Mega Midway"
            self.cash = 50000
            self.goal_days = 0
            self.goal_guests = 0
            self.goal_rating = 0
            self.climate = 1

        starter = RideSlot()
        starter.used = True
        starter.name = "Classic Carousel"
        starter.rtype = "FLAT"
        starter.icon_key = "CAROUSEL"
        starter.excitement = 32
        starter.intensity = 12
        starter.nausea = 8
        starter.ticket_price = 4
        starter.upkeep = 35
        starter.reliability = 96
        starter.is_open = True
        starter.level = 1
        self.plots[0] = starter
        self.calc_stats()

    def calc_stats(self):
        self.active_rides = 0
        self.broken_count = 0
        self.max_guests = 85 + self.scenery_count * 15
        for r in self.plots:
            if not r.used:
                continue
            self.max_guests += 55 + r.level * 15
            if r.is_open:
                if r.broken:
                    self.broken_count += 1
                else:
                    self.active_rides += 1

        r_score = (self.happiness * 5) + (self.cleanliness * 3) + (self.active_rides * 22) + (self.scenery_count * 8) - (self.broken_count * 35)
        if self.guests >= 100:
            r_score += 45
        if self.guests >= 300:
            r_score += 55
        if self.coasters_built >= 1:
            r_score += 40
        self.rating = max(50, min(999, r_score))

    def simulate_one_day(self):
        if self.game_lost:
            return
        self.day += 1
        self.month = ((self.day - 1) // 30) % 12 + 1
        self.year = (self.day - 1) // 360 + 1

        wroll = self.rng.randrange(100)
        if self.climate == 2:
            if wroll < 65:
                self.weather, self.temp_f = "Sunny", 94
            elif wroll < 90:
                self.weather, self.temp_f = "Hot Wind", 99
            else:
                self.weather, self.temp_f = "Rainy", 76
        elif self.climate == 3:
            if wroll < 45:
                self.weather, self.temp_f = "Sunny", 75
            elif wroll < 70:
                self.weather, self.temp_f = "Breezy", 68
            elif wroll < 90:
                self.weather, self.temp_f = "Rainy", 61
            else:
                self.weather, self.temp_f = "Storm", 58
        else:
            if wroll < 55:
                self.weather, self.temp_f = "Sunny", 76
            elif wroll < 80:
                self.weather, self.temp_f = "Breezy", 70
            elif wroll < 94:
                self.weather, self.temp_f = "Rainy", 62
            else:
                self.weather, self.temp_f = "Storm", 57

        total_exc = 0
        self.active_rides = 0
        self.broken_count = 0
        self.last_ride_inc = 0
        self.last_upkeep = 0
        self.max_guests = 85 + self.scenery_count * 15

        for r in self.plots:
            if not r.used:
                continue
            self.max_guests += 55 + r.level * 15
            if not r.is_open:
                continue
            self.last_upkeep += r.upkeep

            if r.broken:
                self.broken_count += 1
                rep_chance = 25 + self.staff_mech * 28
                if self.rng.randrange(100) < rep_chance:
                    r.broken = False
                    self.event_msg = f"Mechanic repaired {r.name} and reopened it!"
            else:
                brk_risk = max(1, 100 - r.reliability - self.staff_mech * 2)
                if self.rng.randrange(100) < brk_risk:
                    r.broken = True
                    self.broken_count += 1
                    self.event_msg = f"Breakdown! {r.name} stalled and needs a Mechanic."
                else:
                    self.active_rides += 1
                    eff_exc = r.excitement + (r.level - 1) * 10
                    total_exc += eff_exc
                    demand = (self.guests * eff_exc) // 140
                    if self.weather == "Rainy" and r.rtype == "COASTER":
                        demand = (demand * 75) // 100
                    if self.weather == "Storm" and r.rtype == "COASTER":
                        demand = (demand * 45) // 100
                    if r.ticket_price * 4 > eff_exc:
                        demand //= 3
                    demand = max(4, min(35 + r.level * 20, demand))
                    r.riders += demand
                    earned = demand * r.ticket_price
                    r.revenue += earned
                    self.last_ride_inc += earned

        fair_entry = 10 + self.active_rides * 5 + self.scenery_count * 2
        entry_diff = self.entry_fee - fair_entry
        new_arr = 12 + (total_exc // 16) + self.mkt_bonus + (self.scenery_pts // 4)
        if self.weather == "Rainy":
            new_arr = (new_arr * 70) // 100
        if self.weather == "Storm":
            new_arr = (new_arr * 45) // 100
        if entry_diff > 0:
            new_arr -= entry_diff
        new_arr = max(2, new_arr)

        depart = max(2, (self.guests // 8) + (100 - self.happiness) // 5)
        self.guests = max(10, min(self.max_guests, self.guests + new_arr - depart))
        if self.guests > self.peak_guests:
            self.peak_guests = self.guests
        self.last_ticket_inc = new_arr * self.entry_fee

        food_demand = self.guests // 3
        drink_demand = self.guests // 3
        if self.temp_f >= 85:
            drink_demand = (drink_demand * 145) // 100
        shop_demand = self.guests // 6
        if self.weather == "Rainy":
            shop_demand = (shop_demand * 150) // 100

        self.last_stall_inc = 0
        if self.stall_burger > 0:
            self.last_stall_inc += food_demand * 4
        if self.stall_fries > 0:
            self.last_stall_inc += food_demand * 3
        if self.stall_drink > 0:
            self.last_stall_inc += drink_demand * 3
        if self.stall_icecream > 0:
            self.last_stall_inc += drink_demand * 4
        if self.stall_shop > 0:
            self.last_stall_inc += shop_demand * 6
        if self.stall_restroom > 0:
            self.last_stall_inc += self.guests // 4

        self.litter = max(0, min(100, self.litter + (self.guests // 22) + self.stall_burger + self.stall_fries - (self.staff_handy * 10)))
        new_vand = max(0, (self.guests // 65) - (self.staff_sec * 8))
        self.vandalism = max(0, min(50, self.vandalism + new_vand - (self.staff_sec * 4)))
        self.cleanliness = max(10, 100 - self.litter - self.vandalism)

        need_pen = 0
        if self.guests > 60:
            if self.stall_burger == 0 and self.stall_fries == 0:
                need_pen += 10
            if self.stall_drink == 0 and self.stall_icecream == 0:
                need_pen += 10
            if self.stall_restroom == 0:
                need_pen += 12

        hap = 55 + (self.active_rides * 4) + (self.staff_ent * 5) + (self.scenery_count * 2) - (self.broken_count * 8) - need_pen - ((100 - self.cleanliness) // 3)
        if entry_diff > 12:
            hap -= 10
        self.happiness = max(5, min(99, hap))

        self.last_wages = (self.staff_handy * 45) + (self.staff_mech * 65) + (self.staff_sec * 50) + (self.staff_ent * 40)
        rd_cost = {0: 0, 1: 75, 2: 160, 3: 300}.get(self.rd_level, 0)
        self.last_interest = (self.loan * 2) // 100
        self.last_net = self.last_ticket_inc + self.last_ride_inc + self.last_stall_inc - self.last_upkeep - self.last_wages - rd_cost - self.last_interest
        self.cash += self.last_net
        self.total_profit += self.last_net

        if self.mkt_days > 0:
            self.mkt_days -= 1
            if self.mkt_days == 0:
                self.mkt_name = "None"
                self.mkt_bonus = 0

        if self.rd_level > 0:
            self.rd_prog += self.rd_level * 14
            if self.rd_prog >= 100:
                self.rd_prog -= 100
                if not self.unlock_slide:
                    self.unlock_slide = True
                    self.event_msg = "R&D Breakthrough: Mega Water Slide unlocked!"
                elif not self.unlock_drop:
                    self.unlock_drop = True
                    self.event_msg = "R&D Breakthrough: Space Drop Tower unlocked!"
                elif not self.unlock_karts:
                    self.unlock_karts = True
                    self.event_msg = "R&D Breakthrough: Cyber Go-Karts unlocked!"
                elif not self.unlock_vr:
                    self.unlock_vr = True
                    self.event_msg = "R&D Breakthrough: VR Motion Simulator unlocked!"
                elif not self.unlock_giga:
                    self.unlock_giga = True
                    self.ach_research = True
                    self.event_msg = "R&D Breakthrough: Hyper Giga Coaster unlocked!"
                elif not self.unlock_swing:
                    self.unlock_swing = True
                    self.event_msg = "R&D Breakthrough: Sky Slinger unlocked!"
                elif not self.unlock_rotor:
                    self.unlock_rotor = True
                    self.event_msg = "R&D Breakthrough: Vortex Rotor unlocked!"
                elif not self.unlock_carpet:
                    self.unlock_carpet = True
                    self.event_msg = "R&D Breakthrough: Flying Carpet unlocked!"

        if self.rng.randrange(100) < 15:
            et = self.rng.randrange(5)
            if et == 0:
                bonus = 300 + self.active_rides * 50
                self.cash += bonus
                self.event_msg = f"Park won Cleanest & Best Value Award! Prize: +${bonus}"
            elif et == 1 and self.guests > 50:
                self.guests = min(self.max_guests, self.guests + 35)
                self.event_msg = "A viral coaster video brought +35 surprise guests!"
            elif et == 2:
                if self.staff_mech == 0:
                    self.cash -= 250
                    self.event_msg = "Safety inspector fined the park $250 (0 Mechanics!)."
                else:
                    self.event_msg = "Safety inspector praised your maintenance crew."
            elif et == 3:
                self.litter = min(100, self.litter + 12)
                self.event_msg = "Busy crowds left extra litter on the main midway."
            elif et == 4 and self.coasters_built >= 1:
                self.happiness = min(99, self.happiness + 6)
                self.event_msg = "Thrill-seekers are raving about your custom roller coaster!"

        self.thought1 = "This park is fun, especially the gentle rides."
        if self.coasters_built >= 1:
            self.thought1 = "That custom roller coaster gave me awesome airtime!"
        if self.broken_count > 0:
            self.thought1 = "Too bad a ride broke down while I was walking over."
        if self.cleanliness < 60:
            self.thought1 = "The paths are getting messy. Hire more Handymen!"
        if self.stall_drink == 0 and self.temp_f >= 85:
            self.thought1 = "It's so hot and there are no drink stalls!"
        if self.stall_restroom == 0 and self.guests > 60:
            self.thought1 = "I really need to find a restroom soon..."

        self.thought2 = "Nice scenery around the midway."
        if self.staff_ent >= 1:
            self.thought2 = "The mascot entertainer made the queue fly by!"
        if self.happiness >= 85:
            self.thought2 = "Best theme park day ever! Great value for money."
        if self.stall_burger == 0 and self.stall_fries == 0 and self.guests > 65:
            self.thought2 = "I'm starving! Where is the food court?"
        if entry_diff > 15:
            self.thought2 = f"The ${self.entry_fee} park entry ticket feels pretty steep."

        self.calc_stats()

        if self.coasters_built >= 1:
            self.ach_coaster = True
        if self.cleanliness >= 95 and self.guests >= 150:
            self.ach_clean = True
        if self.cash >= 50000:
            self.ach_rich = True
        if self.rating >= 900:
            self.ach_five_star = True
        if self.guests >= 500:
            self.ach_crowd = True

        if self.cash < -3000 or self.rating < 150:
            self.game_lost = True
        if self.goal_days > 0 and not self.scen_won and self.day >= self.goal_days and self.guests >= self.goal_guests and self.rating >= self.goal_rating:
            self.scen_won = True
            self.ach_scen = True

    def save(self):
        lines = [
            f"ScenId={self.scen_id}", f"ParkName={self.park_name}", f"Climate={self.climate}",
            f"Day={self.day}", f"Month={self.month}", f"Year={self.year}",
            f"Cash={self.cash}", f"Loan={self.loan}", f"EntryFee={self.entry_fee}",
            f"Guests={self.guests}", f"PeakGuests={self.peak_guests}", f"Rating={self.rating}",
            f"Happiness={self.happiness}", f"Cleanliness={self.cleanliness}", f"Litter={self.litter}", f"Vandalism={self.vandalism}",
            f"SceneryPts={self.scenery_pts}", f"SceneryCount={self.scenery_count}",
            f"GoalDays={self.goal_days}", f"GoalGuests={self.goal_guests}", f"GoalRating={self.goal_rating}", f"ScenWon={self.scen_won}",
            f"StaffHandy={self.staff_handy}", f"StaffMech={self.staff_mech}", f"StaffSec={self.staff_sec}", f"StaffEnt={self.staff_ent}",
            f"RdLevel={self.rd_level}", f"RdProg={self.rd_prog}",
            f"UnlockSlide={self.unlock_slide}", f"UnlockDrop={self.unlock_drop}", f"UnlockKarts={self.unlock_karts}", f"UnlockVR={self.unlock_vr}", f"UnlockGiga={self.unlock_giga}",
            f"UnlockSwing={self.unlock_swing}", f"UnlockRotor={self.unlock_rotor}", f"UnlockCarpet={self.unlock_carpet}",
            f"StallBurger={self.stall_burger}", f"StallFries={self.stall_fries}", f"StallDrink={self.stall_drink}",
            f"StallIceCream={self.stall_icecream}", f"StallShop={self.stall_shop}", f"StallRestroom={self.stall_restroom}",
            f"CoastersBuilt={self.coasters_built}", f"TotalProfit={self.total_profit}",
            f"AchCoaster={self.ach_coaster}", f"AchThrill={self.ach_thrill}", f"AchClean={self.ach_clean}", f"AchCrowd={self.ach_crowd}",
            f"AchFiveStar={self.ach_five_star}", f"AchRich={self.ach_rich}", f"AchResearch={self.ach_research}", f"AchScen={self.ach_scen}",
        ]
        for i, r in enumerate(self.plots):
            segs = ",".join(str(x) for x in r.coaster_segments)
            safe_name = r.name.replace("|", " ")
            lines.append(
                f"Plot{i}={r.used}|{safe_name}|{r.rtype}|{r.icon_key}|{r.excitement}|{r.intensity}|{r.nausea}|"
                f"{r.ticket_price}|{r.upkeep}|{r.reliability}|{r.broken}|{r.is_open}|{r.level}|{r.riders}|{r.revenue}|{segs}"
            )
        parent_dir = os.path.dirname(self.save_file_path)
        if parent_dir:
            os.makedirs(parent_dir, exist_ok=True)
        with open(self.save_file_path, "w", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(lines) + "\n")

    def load(self):
        if not os.path.exists(self.save_file_path):
            return False
        try:
            d = {}
            with open(self.save_file_path, "r", encoding="utf-8") as f:
                for raw in f:
                    line = raw.strip()
                    if "=" in line:
                        k, v = line.split("=", 1)
                        d[k] = v

            def as_bool(key):
                return d[key].strip().lower() == "true"

            self.scen_id = int(d["ScenId"])
            self.park_name = d["ParkName"]
            self.climate = int(d["Climate"])
            self.day = int(d["Day"])
            self.month = int(d["Month"])
            self.year = int(d["Year"])
            self.cash = int(d["Cash"])
            self.loan = int(d["Loan"])
            self.entry_fee = int(d["EntryFee"])
            self.guests = int(d["Guests"])
            self.peak_guests = int(d["PeakGuests"])
            self.rating = int(d["Rating"])
            self.happiness = int(d["Happiness"])
            self.cleanliness = int(d["Cleanliness"])
            self.litter = int(d["Litter"])
            self.vandalism = int(d["Vandalism"])
            self.scenery_pts = int(d["SceneryPts"])
            self.scenery_count = int(d["SceneryCount"])
            self.goal_days = int(d["GoalDays"])
            self.goal_guests = int(d["GoalGuests"])
            self.goal_rating = int(d["GoalRating"])
            self.scen_won = as_bool("ScenWon")
            self.staff_handy = int(d["StaffHandy"])
            self.staff_mech = int(d["StaffMech"])
            self.staff_sec = int(d["StaffSec"])
            self.staff_ent = int(d["StaffEnt"])
            self.rd_level = int(d["RdLevel"])
            self.rd_prog = int(d["RdProg"])
            self.unlock_slide = as_bool("UnlockSlide")
            self.unlock_drop = as_bool("UnlockDrop")
            self.unlock_karts = as_bool("UnlockKarts")
            self.unlock_vr = as_bool("UnlockVR")
            self.unlock_giga = as_bool("UnlockGiga")
            self.unlock_swing = as_bool("UnlockSwing") if "UnlockSwing" in d else False
            self.unlock_rotor = as_bool("UnlockRotor") if "UnlockRotor" in d else False
            self.unlock_carpet = as_bool("UnlockCarpet") if "UnlockCarpet" in d else False
            self.stall_burger = int(d["StallBurger"])
            self.stall_fries = int(d["StallFries"])
            self.stall_drink = int(d["StallDrink"])
            self.stall_icecream = int(d["StallIceCream"])
            self.stall_shop = int(d["StallShop"])
            self.stall_restroom = int(d["StallRestroom"])
            self.coasters_built = int(d["CoastersBuilt"])
            self.total_profit = int(d["TotalProfit"])
            self.ach_coaster = as_bool("AchCoaster")
            self.ach_thrill = as_bool("AchThrill")
            self.ach_clean = as_bool("AchClean")
            self.ach_crowd = as_bool("AchCrowd")
            self.ach_five_star = as_bool("AchFiveStar")
            self.ach_rich = as_bool("AchRich")
            self.ach_research = as_bool("AchResearch")
            self.ach_scen = as_bool("AchScen")

            for i in range(10):
                r = RideSlot()
                pval = d.get(f"Plot{i}", "")
                if pval:
                    flds = pval.split("|")
                    if len(flds) >= 15:
                        r.used = flds[0].strip().lower() == "true"
                        r.name = flds[1]
                        r.rtype = flds[2]
                        r.icon_key = flds[3]
                        r.excitement = int(flds[4])
                        r.intensity = int(flds[5])
                        r.nausea = int(flds[6])
                        r.ticket_price = int(flds[7])
                        r.upkeep = int(flds[8])
                        r.reliability = int(flds[9])
                        r.broken = flds[10].strip().lower() == "true"
                        r.is_open = flds[11].strip().lower() == "true"
                        r.level = int(flds[12])
                        r.riders = int(flds[13])
                        r.revenue = int(flds[14])
                        if len(flds) >= 16 and flds[15]:
                            r.coaster_segments = [int(x) for x in flds[15].split(",") if x.strip().isdigit()]
                self.plots[i] = r

            self.game_lost = False
            self.event_msg = "Saved park loaded successfully!"
            self.calc_stats()
            return True
        except Exception:
            return False


class CoasterStudioDialog(tk.Toplevel):
    CHASSIS = [
        ("Wooden Twister", 3200, 42, 28, 16, 90, "#cd824b"),
        ("Steel Looping", 4600, 46, 36, 22, 120, "#58a6eb"),
        ("Inverted Coaster", 5800, 50, 40, 26, 150, "#b969e1"),
        ("Junior Mine Train", 2600, 36, 20, 10, 70, "#d7af46"),
        ("Hyper Giga Coaster", 9500, 58, 42, 22, 210, "#eb5f5f"),
    ]
    PIECES = {
        1: ("Lift Hill", 250, 4, 3, 1),
        2: ("Steep Drop", 320, 9, 8, 5),
        3: ("Camelback", 280, 7, 4, 4),
        4: ("Vert Loop", 500, 11, 12, 9),
        5: ("Corkscrew", 480, 10, 11, 10),
        6: ("Helix", 300, 6, 6, 6),
        7: ("Tunnel", 380, 8, 5, 3),
        8: ("Splash", 420, 9, 4, 2),
        9: ("Brake Run", 180, 1, -4, -6),
        10: ("Standard Hill", 220, 6, 3, 2),
        11: ("Standard Drop", 260, 7, 6, 4),
        12: ("Cutback Turn", 360, 8, 7, 5),
        13: ("Launch Track", 620, 13, 8, 3),
    }

    def __init__(self, parent, park, plot_index, on_built):
        super().__init__(parent)
        self.park = park
        self.target_plot = plot_index
        self.on_built = on_built
        self.selected_chassis = 0
        self.segs = [1, 2, 3]
        self.testing = False
        self.test_result = 0
        self.train_dist = 0.0
        self.train_speed = 0.0
        self.train_time = 0.0
        self.top_speed = 0.0
        self.test_status = ""
        self.GRAVITY = 520.0

        self.title(f"Coaster Studio - Visual Track Designer (Plot {plot_index + 1})")
        self.geometry("820x640")
        self.resizable(False, False)
        self.configure(bg="#181a20")
        self.transient(parent)
        self.lift()

        tk.Label(self, text="COASTER STUDIO - DESIGN & TEST YOUR CUSTOM ROLLER COASTER", font=("Sans", 12, "bold"), bg="#181a20", fg="#48b99b").pack(anchor="w", padx=16, pady=(10, 6))

        self.canvas = tk.Canvas(self, width=784, height=230, bg="#12161e", highlightthickness=0)
        self.canvas.pack(padx=16)

        row_top = tk.Frame(self, bg="#181a20")
        row_top.pack(fill="x", padx=16, pady=(10, 4))

        tk.Label(row_top, text="Coaster Type:", font=("Sans", 9, "bold"), bg="#181a20", fg="#ffffff").pack(side="left")
        choices = [
            f"{c[0]} ({'LOCKED R&D' if (idx == 4 and not park.unlock_giga) else f'${c[1]}'})"
            for idx, c in enumerate(self.CHASSIS)
        ]
        self.cmb_var = tk.StringVar(value=choices[0])
        self.cmb = ttk.Combobox(row_top, textvariable=self.cmb_var, values=choices, state="readonly", width=30)
        self.cmb.pack(side="left", padx=(8, 18))
        self.cmb.bind("<<ComboboxSelected>>", self.on_chassis_change)

        tk.Label(row_top, text="Coaster Name:", font=("Sans", 9, "bold"), bg="#181a20", fg="#ffffff").pack(side="left")
        self.name_var = tk.StringVar(value="Krill Cyclone")
        tk.Entry(row_top, textvariable=self.name_var, bg="#232630", fg="#ffffff", insertbackground="#ffffff", width=28, bd=1, relief="solid").pack(side="left", padx=8, ipady=2)

        row_stats = tk.Frame(self, bg="#181a20")
        row_stats.pack(fill="x", padx=16, pady=(4, 2))
        self.lbl_stats = tk.Label(row_stats, text="", font=("Sans", 10, "bold"), bg="#181a20", fg="#58a6eb")
        self.lbl_stats.pack(side="left")
        self.lbl_cost = tk.Label(row_stats, text="", font=("Sans", 10, "bold"), bg="#181a20", fg="#f0c355")
        self.lbl_cost.pack(side="right")

        self.lbl_warn = tk.Label(self, text="", font=("Sans", 8), bg="#181a20", fg="#eb7362")
        self.lbl_warn.pack(anchor="w", padx=16, pady=(0, 6))

        grid_frm = tk.Frame(self, bg="#181a20")
        grid_frm.pack(fill="x", padx=16)
        for pid in range(1, 14):
            pname, pcost, *_ = self.PIECES[pid]
            r, c = (pid - 1) // 5, (pid - 1) % 5
            b = tk.Button(grid_frm, text=f"{pname}\n+${pcost}", width=17, bg="#2a2e3a", fg="#ffffff", bd=1, highlightbackground="#48b99b", font=("Sans", 8, "bold"), command=lambda p=pid: self.add_piece(p))
            b.grid(row=r, column=c, padx=4, pady=3)
        tk.Button(grid_frm, text="Undo Piece", width=17, height=2, bg="#463237", fg="#ffffff", bd=0, font=("Sans", 8, "bold"), command=self.undo_piece).grid(row=2, column=4, padx=4, pady=3)

        bot = tk.Frame(self, bg="#181a20")
        bot.pack(fill="x", padx=16, pady=10)
        tk.Button(bot, text="RUN TEST TRAIN", width=22, pady=7, bg="#58a6eb", fg="#ffffff", bd=0, font=("Sans", 9, "bold"), command=self.start_test).pack(side="left", padx=(0, 10))
        tk.Button(bot, text="BUILD & OPEN COASTER", width=32, pady=7, bg="#48b99b", fg="#ffffff", bd=0, font=("Sans", 9, "bold"), command=self.build_coaster).pack(side="left", padx=(0, 10))
        tk.Button(bot, text="Cancel", width=16, pady=7, bg="#373a46", fg="#ffffff", bd=0, command=self.destroy).pack(side="right")

        self.update_stats()
        self.draw_blueprint()

    def on_chassis_change(self, _e=None):
        idx = self.cmb.current()
        if idx == 4 and not self.park.unlock_giga:
            messagebox.showinfo("Coaster Studio", "Unlock Hyper Giga Coaster via R&D Research first!", parent=self)
            self.cmb.current(self.selected_chassis)
            return
        self.selected_chassis = idx
        self.stop_test()
        self.update_stats()
        self.draw_blueprint()

    def add_piece(self, pid):
        if len(self.segs) >= 10:
            messagebox.showinfo("Coaster Studio", "Max 10 track pieces reached!", parent=self)
            return
        self.stop_test()
        self.segs.append(pid)
        self.update_stats()
        self.draw_blueprint()

    def undo_piece(self):
        if self.segs:
            self.stop_test()
            self.segs.pop()
            self.update_stats()
            self.draw_blueprint()

    def calc_totals(self):
        _, cost, exc, inten, nau, _upk, _col = self.CHASSIS[self.selected_chassis]
        for s in self.segs:
            _, pc, pe, pi, pn = self.PIECES[s]
            cost += pc
            exc += pe
            inten += pi
            nau += pn
        return cost, exc, max(10, inten), max(5, nau)

    def update_stats(self):
        cost, exc, inten, nau = self.calc_totals()
        self.lbl_stats.configure(text=f"Segments: {len(self.segs)}/10   |   Excitement: {exc}   |   Intensity: {inten}   |   Nausea: {nau}")
        self.lbl_cost.configure(text=f"Cost: ${cost:,} (Cash: ${self.park.cash:,})")
        if self.test_status:
            self.lbl_warn.configure(text=self.test_status)
        elif inten > 98:
            self.lbl_warn.configure(text="Warning: Extreme G-forces! Add a Brake Run to keep guests comfortable.")
        elif nau > 85:
            self.lbl_warn.configure(text="Warning: High nausea! Guests may feel sick after riding.")
        else:
            self.lbl_warn.configure(text="Track blueprint looks great! Click 'RUN TEST TRAIN' for a gravity/momentum test run.")

    def start_test(self):
        if len(self.segs) < 3:
            messagebox.showinfo("Coaster Studio", "Add at least 3 track pieces first!", parent=self)
            return
        self.testing = True
        self.test_result = 0
        self.train_dist = 0.0
        self.train_speed = 150.0
        self.train_time = 0.0
        self.top_speed = self.train_speed
        self.test_status = "Test run starting..."
        self.step_test()

    def stop_test(self):
        self.testing = False
        self.test_result = 0
        self.test_status = ""

    def advance_test(self, dt):
        path = self.build_track_path(784, 230)
        if len(path) < 2:
            return False
        total = path[-1][2]
        idx = 0
        while idx < len(path) - 2 and path[idx + 1][2] < self.train_dist:
            idx += 1
        ax, ay, adist, _ = path[idx]
        bx, by, bdist, mode = path[idx + 1]
        seg_len = bdist - adist
        slope = (by - ay) / seg_len if seg_len > 0.001 else 0.0

        if mode == 1:
            self.train_speed = 160.0
        elif mode == 2:
            self.train_speed = min(520.0, self.train_speed + 1250.0 * dt)
        elif mode == 3:
            self.train_speed = max(90.0, self.train_speed - 900.0 * dt)
        else:
            accel = self.GRAVITY * slope - 0.06 * self.train_speed
            self.train_speed += accel * dt
            if self.train_speed <= 0.0:
                self.train_speed = 0.0
                self.test_result = -1
                self.test_status = "TEST FAILED: Train stalled on a hill! Add a Lift Hill or Launch Track before it."
                return False

        if self.train_speed > self.top_speed:
            self.top_speed = self.train_speed
        self.train_dist += self.train_speed * dt
        self.train_time += dt
        if self.train_dist >= total:
            self.train_dist = total
            self.test_result = 1
            avg = total / self.train_time if self.train_time > 0.01 else 0.0
            self.test_status = f"TEST PASSED! Top speed: {self.top_speed * 0.25:,.0f} km/h | Avg: {avg * 0.25:,.0f} km/h | Time: {self.train_time:0.1f}s"
            return False
        self.lbl_warn.configure(text=f"Test Run: {self.train_speed * 0.25:,.0f} km/h   |   Distance: {self.train_dist:,.0f}/{total:,.0f} px   |   Segments: {len(self.segs)}/10")
        return True

    def step_test(self):
        if not self.testing or not self.winfo_exists():
            return
        if not self.advance_test(0.016):
            self.testing = False
            self.update_stats()
        self.draw_blueprint()
        if self.testing:
            self.after(16, self.step_test)

    def build_track_path(self, w, h, with_decor=False):
        path = [(28.0, float(h - 50), 0.0, 0)]
        base_y = float(h - 50)
        cur_x, cur_y = 28.0, base_y
        step_w = min(70.0, (w - 80.0) / max(1, len(self.segs))) if self.segs else 60.0
        loops, tunnels, splashes = [], [], []

        def add(x, y, mode):
            y = max(44.0, min(base_y, y))
            path.append((x, y, 0.0, mode))

        for s in self.segs:
            if s == 1:
                cur_x += step_w
                cur_y = max(46.0, cur_y - 58.0)
                add(cur_x, cur_y, 1)
            elif s == 2:
                cur_x += step_w
                cur_y = min(base_y, cur_y + 75.0)
                add(cur_x, cur_y, 0)
            elif s == 3:
                add(cur_x + step_w * 0.5, cur_y - 40.0, 0)
                cur_x += step_w
                add(cur_x, cur_y, 0)
            elif s == 4:
                lcx, lcy = cur_x + step_w * 0.5, cur_y - 26.0
                for k in range(32):
                    a = math.pi / 2.0 + k * math.pi * 2.0 / 32.0
                    add(lcx + math.cos(a) * 24.0, lcy + math.sin(a) * 24.0, 0)
                cur_x += step_w
                add(cur_x, cur_y, 0)
            elif s == 5:
                add(cur_x + step_w * 0.35, cur_y - 22.0, 0)
                add(cur_x + step_w * 0.65, cur_y + 18.0, 0)
                cur_x += step_w
                add(cur_x, cur_y, 0)
            elif s == 6:
                add(cur_x + step_w * 0.5, cur_y + 14.0, 0)
                cur_x += step_w
                add(cur_x, cur_y, 0)
            elif s == 7:
                tunnels.append((cur_x + 4, max(44.0, cur_y - 18.0), cur_x + step_w - 4, max(44.0, cur_y - 18.0) + 28))
                cur_x += step_w
                add(cur_x, cur_y, 0)
            elif s == 8:
                splashes.append((cur_x + 2, h - 38, cur_x + step_w - 2, h - 24))
                cur_x += step_w
                cur_y = float(h - 46)
                add(cur_x, cur_y, 0)
            elif s == 9:
                cur_x += step_w
                add(cur_x, cur_y, 3)
            elif s == 10:
                add(cur_x + step_w * 0.5, cur_y - 46.0, 0)
                cur_x += step_w
                add(cur_x, cur_y, 0)
            elif s == 11:
                add(cur_x + step_w * 0.40, cur_y + 18.0, 0)
                add(cur_x + step_w * 0.75, cur_y + 48.0, 0)
                cur_x += step_w
                cur_y = min(base_y, cur_y + 62.0)
                add(cur_x, cur_y, 0)
            elif s == 12:
                sy = cur_y
                add(cur_x + step_w * 0.30, sy - 34.0, 0)
                add(cur_x + step_w * 0.62, sy - 30.0, 0)
                add(cur_x + step_w * 0.55, sy + 6.0, 0)
                add(cur_x + step_w * 0.18, sy + 16.0, 0)
                add(cur_x + step_w * 0.30, sy + 40.0, 0)
                add(cur_x + step_w * 0.72, sy + 46.0, 0)
                cur_x += step_w
                cur_y = min(base_y, sy + 30.0)
                add(cur_x, cur_y, 0)
            elif s == 13:
                cur_x += step_w
                cur_y = max(46.0, cur_y - 8.0)
                add(cur_x, cur_y, 2)
            else:
                cur_x += step_w
                add(cur_x, cur_y, 0)

        dist = 0.0
        out = []
        prev_x, prev_y = path[0][0], path[0][1]
        for i, (x, y, _d, mode) in enumerate(path):
            if i > 0:
                dist += math.hypot(x - prev_x, y - prev_y)
            out.append((x, y, dist, mode))
            prev_x, prev_y = x, y
        if with_decor:
            return out, tunnels, splashes
        return out

    def draw_blueprint(self):
        c = self.canvas
        c.delete("all")
        w, h = 784, 230
        c.create_rectangle(0, 0, w, h, fill="#162135", outline="")
        for x in range(0, w, 32):
            c.create_line(x, 0, x, h - 30, fill="#223048")
        for y in range(0, h - 30, 32):
            c.create_line(0, y, w, y, fill="#223048")
        c.create_rectangle(0, h - 34, w, h, fill="#2c6e3e", outline="")

        path, tunnels, splashes = self.build_track_path(w, h, True)

        for i in range(0, len(path), 2):
            px, py = path[i][0], path[i][1]
            c.create_line(px, py, px, h - 34, fill="#8c96a5", width=2)
        for sp in splashes:
            c.create_rectangle(*sp, fill="#46aff0", outline="")
        for tn in tunnels:
            c.create_rectangle(*tn, fill="#41414e", outline="")
        c.create_rectangle(10, h - 60, 36, h - 34, fill="#b4413c", outline="")

        rail_col = self.CHASSIS[self.selected_chassis][6]
        if len(path) >= 2:
            flat = []
            for px, py, _d, _m in path:
                flat.extend((px, py))
            c.create_line(*flat, fill=rail_col, width=4)

        for i in range(len(path) - 1):
            if path[i + 1][3] != 2:
                continue
            mx = (path[i][0] + path[i + 1][0]) / 2.0
            my = (path[i][1] + path[i + 1][1]) / 2.0
            c.create_line(mx - 7, my - 7, mx + 2, my, fill="#ffe15a", width=2)
            c.create_line(mx + 2, my, mx - 7, my + 7, fill="#ffe15a", width=2)

        if self.testing and len(path) >= 2:
            total = path[-1][2]
            d = min(self.train_dist, total)
            idx = 0
            while idx < len(path) - 2 and path[idx + 1][2] < d:
                idx += 1
            ax, ay, adist, _ = path[idx]
            bx, by, bdist, _ = path[idx + 1]
            seg_len = max(0.001, bdist - adist)
            t = max(0.0, min(1.0, (d - adist) / seg_len))
            tx = ax + (bx - ax) * t
            ty = ay + (by - ay) * t
            c.create_rectangle(tx - 10, ty - 10, tx + 10, ty, fill="#ffdc4b", outline="")
            c.create_oval(tx - 7, ty - 3, tx - 2, ty + 2, fill="#000000", outline="")
            c.create_oval(tx + 2, ty - 3, tx + 7, ty + 2, fill="#000000", outline="")

    def build_coaster(self):
        if len(self.segs) < 3:
            messagebox.showinfo("Coaster Studio", "Add at least 3 track pieces first!", parent=self)
            return
        cost, exc, inten, nau = self.calc_totals()
        if self.park.cash < cost:
            messagebox.showinfo("Coaster Studio", f"Not enough cash! Need ${cost:,}, have ${self.park.cash:,}.", parent=self)
            return

        cname = self.name_var.get().strip() or f"{self.CHASSIS[self.selected_chassis][0]} Express"
        rec_price = min(22, 8 + (exc // 10))
        self.park.cash -= cost
        self.park.coasters_built += 1
        self.park.ach_coaster = True
        if exc >= 90:
            self.park.ach_thrill = True

        r = RideSlot()
        r.used = True
        r.name = cname
        r.rtype = "COASTER"
        r.icon_key = "COASTER"
        r.excitement = exc
        r.intensity = inten
        r.nausea = nau
        r.ticket_price = rec_price
        r.upkeep = self.CHASSIS[self.selected_chassis][5]
        r.reliability = 93
        r.is_open = True
        r.level = 1
        r.coaster_segments = list(self.segs)
        self.park.plots[self.target_plot] = r

        self.park.event_msg = f"Grand Opening: {cname} opened on Plot {self.target_plot + 1} (${rec_price}/ride)!"
        self.park.calc_stats()
        self.on_built()
        self.destroy()


class MainGameApp(tk.Tk):
    FLAT_RIDES = [
        ("Classic Carousel", "FLAT", "CAROUSEL", 32, 12, 8, 4, 35, 1200),
        ("Ferris Wheel", "GENTLE", "FERRIS", 45, 18, 12, 5, 45, 1800),
        ("Bumper Cars", "FLAT", "BUMPER", 52, 35, 18, 5, 55, 2200),
        ("Haunted Mansion", "GENTLE", "HAUNTED", 62, 40, 22, 6, 65, 2800),
        ("Pirate Ship", "THRILL", "PIRATE", 68, 58, 42, 7, 75, 3400),
        ("Log Flume", "WATER", "FLUME", 76, 52, 30, 8, 95, 4500),
        ("Mega Water Slide", "WATER", "SLIDE", 82, 60, 34, 9, 110, 5200),
        ("Space Drop Tower", "THRILL", "DROP", 88, 82, 50, 10, 130, 6500),
        ("Cyber Go-Karts", "FLAT", "KARTS", 92, 68, 28, 11, 145, 7400),
        ("VR Motion Sim", "FLAT", "VR", 96, 75, 48, 12, 160, 8800),
        ("Sky Slinger", "THRILL", "SWING", 90, 70, 44, 10, 140, 7000),
        ("Vortex Rotor", "THRILL", "ROTOR", 94, 66, 40, 11, 160, 8200),
        ("Flying Carpet", "THRILL", "CARPET", 98, 78, 50, 12, 180, 9600),
    ]

    def __init__(self, save_path):
        super().__init__()
        self.park = ParkState(save_path)
        self.title("Cindercrest Springs 2D (Linux Graphical Edition)")
        self.geometry("1080x670")
        self.minsize(1040, 640)
        self.configure(bg="#14161c")

        self.sim_speed = 0
        self.sim_ms_acc = 0
        self.anim_tick = 0.0
        self.hovered_plot = -1
        self.shown_win = False

        self.plot_rects = [
            (22 + (i % 5) * 128, 62 + (i // 5) * 192, 22 + (i % 5) * 128 + 112, 62 + (i // 5) * 192 + 112)
            for i in range(10)
        ]

        rng = self.park.rng
        shirts = ["#dc143c", "#ffd700", "#00bfff", "#ff69b4", "#ffa500", "#32cd32", "#ee82ee"]
        self.guest_dots = [
            {
                "x": float(40 + rng.randrange(560)),
                "y": float(194 + rng.randrange(24) if i % 2 == 0 else 388 + rng.randrange(24)),
                "vx": (1 if rng.randrange(2) == 0 else -1) * (0.8 + rng.random() * 0.9),
                "vy": (rng.random() - 0.5) * 0.25,
                "shirt": rng.choice(shirts),
            }
            for i in range(40)
        ]
        self.rain_drops = [
            {"x": float(rng.randrange(700)), "y": float(rng.randrange(500)), "spd": 6.0 + rng.randrange(6)}
            for _ in range(55)
        ]

        self.build_ui()
        self.after(120, self.show_startup_menu)
        self.after(45, self.anim_loop)

    def build_ui(self):
        top = tk.Frame(self, bg="#1c1f28", height=74)
        top.pack(side="top", fill="x")
        top.pack_propagate(False)

        top_left = tk.Frame(top, bg="#1c1f28")
        top_left.pack(side="left", padx=14, pady=6)
        self.lbl_header = tk.Label(top_left, text="", font=("Sans", 12, "bold"), bg="#1c1f28", fg="#48b99b")
        self.lbl_header.pack(anchor="w")
        self.lbl_status = tk.Label(top_left, text="", font=("Sans", 9, "bold"), bg="#1c1f28", fg="#ffffff")
        self.lbl_status.pack(anchor="w")
        self.lbl_goal = tk.Label(top_left, text="", font=("Sans", 8), bg="#1c1f28", fg="#b4bed2")
        self.lbl_goal.pack(anchor="w")

        top_right = tk.Frame(top, bg="#1c1f28")
        top_right.pack(side="right", padx=14, pady=16)
        self.btn_spd0 = tk.Button(top_right, text="Pause", width=8, pady=6, bg="#48b99b", fg="#ffffff", bd=0, font=("Sans", 9, "bold"), command=lambda: self.set_speed(0))
        self.btn_spd0.pack(side="left", padx=3)
        self.btn_spd1 = tk.Button(top_right, text="Play 1x", width=8, pady=6, bg="#2e323e", fg="#ffffff", bd=0, font=("Sans", 9, "bold"), command=lambda: self.set_speed(1))
        self.btn_spd1.pack(side="left", padx=3)
        self.btn_spd3 = tk.Button(top_right, text="Fast 3x", width=8, pady=6, bg="#2e323e", fg="#ffffff", bd=0, font=("Sans", 9, "bold"), command=lambda: self.set_speed(3))
        self.btn_spd3.pack(side="left", padx=3)
        tk.Button(top_right, text="+1 Day", width=8, pady=6, bg="#58a6eb", fg="#ffffff", bd=0, font=("Sans", 9, "bold"), command=lambda: self.advance_days(1)).pack(side="left", padx=(6, 0))

        bot = tk.Frame(self, bg="#1c1f28", height=54)
        bot.pack(side="bottom", fill="x")
        bot.pack_propagate(False)
        self.lbl_news = tk.Label(bot, text="", font=("Sans", 9, "bold"), bg="#1c1f28", fg="#f5cd5f")
        self.lbl_news.pack(anchor="w", padx=14, pady=(6, 0))
        self.lbl_thoughts = tk.Label(bot, text="", font=("Sans", 8), bg="#1c1f28", fg="#bed2e6")
        self.lbl_thoughts.pack(anchor="w", padx=14)

        side = tk.Frame(self, bg="#1a1c24", width=390)
        side.pack(side="right", fill="y", padx=4, pady=4)
        side.pack_propagate(False)

        self.tabs = ttk.Notebook(side)
        self.tabs.pack(fill="both", expand=True)

        self.build_tab_rides()
        self.build_tab_stalls()
        self.build_tab_staff_rd()
        self.build_tab_finance()
        self.build_tab_park()

        self.canvas = tk.Canvas(self, bg="#3a8642", highlightthickness=0)
        self.canvas.pack(side="left", fill="both", expand=True)
        self.canvas.bind("<Motion>", self.on_canvas_motion)
        self.canvas.bind("<Button-1>", self.on_canvas_click)

    def build_tab_rides(self):
        tp = tk.Frame(self.tabs, bg="#1a1c24")
        self.tabs.add(tp, text="Rides")
        tk.Button(tp, text="OPEN COASTER STUDIO (Custom Roller Coaster)", bg="#eb7362", fg="#ffffff", bd=0, pady=8, font=("Sans", 9, "bold"), command=self.open_coaster_first_free).pack(fill="x", padx=8, pady=(8, 6))
        for idx, (name, rtype, icon, exc, inten, nau, prc, upk, cost) in enumerate(self.FLAT_RIDES):
            tk.Button(
                tp,
                text=f"{name} (${cost:,}) | Exc:{exc} Upk:${upk}/d",
                anchor="w",
                padx=8,
                pady=4,
                bg="#282c38",
                fg="#ffffff",
                bd=1,
                font=("Sans", 8, "bold"),
                command=lambda i=idx, n=name, t=rtype, ic=icon, ex=exc, it=inten, na=nau, p=prc, u=upk, c=cost: self.try_build_flat(i, n, t, ic, ex, it, na, p, u, c),
            ).pack(fill="x", padx=8, pady=2)

    def build_tab_stalls(self):
        tp = tk.Frame(self.tabs, bg="#1a1c24")
        self.tabs.add(tp, text="Stalls")
        stalls = [
            ("Burger Stand ($450)", 450),
            ("Golden Fries ($380)", 380),
            ("Lemonade / Soda ($400)", 400),
            ("Ice Cream Parlor ($520)", 520),
            ("Souvenir & Rain ($650)", 650),
            ("Restroom Block ($300)", 300),
        ]
        for idx, (label, cost) in enumerate(stalls):
            tk.Button(tp, text=f"+ Build {label}", anchor="w", padx=10, pady=6, bg="#2a2e3a", fg="#ffffff", bd=1, font=("Sans", 9, "bold"), command=lambda i=idx, c=cost: self.build_stall(i, c)).pack(fill="x", padx=10, pady=3)

        tk.Label(tp, text="SCENERY & PATH ENHANCEMENTS:", font=("Sans", 9, "bold"), bg="#1a1c24", fg="#48b99b").pack(anchor="w", padx=10, pady=(12, 4))
        scenery = [
            ("Flower Garden & Lamps ($250 | +6 pts)", 250, 6, 0),
            ("Marble Plaza Fountain ($600 | +15 pts)", 600, 15, 5),
            ("Animatronic Dragon ($1,400 | +35 pts)", 1400, 35, 0),
        ]
        for label, cost, pts, lit_clr in scenery:
            tk.Button(tp, text=f"+ {label}", anchor="w", padx=10, pady=6, bg="#24342e", fg="#ffffff", bd=1, font=("Sans", 8, "bold"), command=lambda c=cost, p=pts, lc=lit_clr: self.build_scenery(c, p, lc)).pack(fill="x", padx=10, pady=3)

    def build_tab_staff_rd(self):
        tp = tk.Frame(self.tabs, bg="#1a1c24")
        self.tabs.add(tp, text="Staff & R&D")
        self.lbl_staff = tk.Label(tp, text="", justify="left", font=("Sans", 9), bg="#1a1c24", fg="#ffffff")
        self.lbl_staff.pack(anchor="w", padx=10, pady=(10, 8))

        roles = ["Handyman ($45/d)", "Mechanic ($65/d)", "Security ($50/d)", "Entertainer ($40/d)"]
        for idx, role in enumerate(roles):
            row = tk.Frame(tp, bg="#1a1c24")
            row.pack(fill="x", padx=10, pady=3)
            tk.Button(row, text=f"+ Hire {role}", width=24, pady=5, bg="#283e36", fg="#ffffff", bd=0, font=("Sans", 8, "bold"), command=lambda r=idx: self.adjust_staff(r, 1)).pack(side="left")
            tk.Button(row, text="- Fire", width=12, pady=5, bg="#482c30", fg="#ffffff", bd=0, font=("Sans", 8, "bold"), command=lambda r=idx: self.adjust_staff(r, -1)).pack(side="right")

        self.lbl_rd = tk.Label(tp, text="", justify="left", font=("Sans", 8), bg="#1a1c24", fg="#bed7f0")
        self.lbl_rd.pack(anchor="w", padx=10, pady=(14, 8))

        rd_row = tk.Frame(tp, bg="#1a1c24")
        rd_row.pack(fill="x", padx=10)
        for lvl, lbl in [(0, "None ($0)"), (1, "Low ($75)"), (2, "Norm ($160)"), (3, "High ($300)")]:
            tk.Button(rd_row, text=lbl, width=9, pady=6, bg="#2c303e", fg="#ffffff", bd=1, font=("Sans", 8, "bold"), command=lambda lv=lvl: self.set_rd(lv)).pack(side="left", padx=2)

    def build_tab_finance(self):
        tp = tk.Frame(self.tabs, bg="#1a1c24")
        self.tabs.add(tp, text="Finance")
        self.lbl_ledger = tk.Label(tp, text="", justify="left", font=("Monospace", 9), bg="#1a1c24", fg="#ffffff")
        self.lbl_ledger.pack(anchor="w", padx=10, pady=(10, 10))

        r1 = tk.Frame(tp, bg="#1a1c24")
        r1.pack(fill="x", padx=10, pady=3)
        tk.Button(r1, text="Entry Fee +$5", width=17, pady=6, bg="#2a303c", fg="#ffffff", bd=0, font=("Sans", 9, "bold"), command=lambda: self.adjust_entry(5)).pack(side="left")
        tk.Button(r1, text="Entry Fee -$5", width=17, pady=6, bg="#2a303c", fg="#ffffff", bd=0, font=("Sans", 9, "bold"), command=lambda: self.adjust_entry(-5)).pack(side="right")

        r2 = tk.Frame(tp, bg="#1a1c24")
        r2.pack(fill="x", padx=10, pady=3)
        tk.Button(r2, text="Borrow +$2,500", width=17, pady=6, bg="#37412d", fg="#ffffff", bd=0, font=("Sans", 9, "bold"), command=self.borrow_loan).pack(side="left")
        tk.Button(r2, text="Repay -$2,500", width=17, pady=6, bg="#4b3030", fg="#ffffff", bd=0, font=("Sans", 9, "bold"), command=self.repay_loan).pack(side="right")

        tk.Button(tp, text="TV Ad Campaign ($900 / 5 Days)", pady=7, bg="#58a6eb", fg="#ffffff", bd=0, font=("Sans", 9, "bold"), command=lambda: self.start_mkt("Local TV Ad", 900, 5, 14)).pack(fill="x", padx=10, pady=(14, 4))
        tk.Button(tp, text="Viral Coaster Campaign ($1,600 / 7 Days)", pady=7, bg="#a082e1", fg="#ffffff", bd=0, font=("Sans", 9, "bold"), command=lambda: self.start_mkt("Viral Coaster Ad", 1600, 7, 24)).pack(fill="x", padx=10, pady=4)

    def build_tab_park(self):
        tp = tk.Frame(self.tabs, bg="#1a1c24")
        self.tabs.add(tp, text="Park & Save")
        self.lbl_guest_info = tk.Label(tp, text="", justify="left", wraplength=350, font=("Sans", 8), bg="#1a1c24", fg="#ffffff")
        self.lbl_guest_info.pack(anchor="w", padx=10, pady=(10, 8))
        self.lbl_ach = tk.Label(tp, text="", justify="left", font=("Sans", 8), bg="#1a1c24", fg="#f5cd5f")
        self.lbl_ach.pack(anchor="w", padx=10, pady=(4, 12))

        row_sl = tk.Frame(tp, bg="#1a1c24")
        row_sl.pack(fill="x", padx=10, pady=4)
        tk.Button(row_sl, text="Save Park", width=17, pady=7, bg="#48b99b", fg="#ffffff", bd=0, font=("Sans", 9, "bold"), command=self.save_park).pack(side="left")
        tk.Button(row_sl, text="Load Park", width=17, pady=7, bg="#58a6eb", fg="#ffffff", bd=0, font=("Sans", 9, "bold"), command=self.load_park).pack(side="right")

        tk.Button(tp, text="New Scenario / Main Menu", pady=7, bg="#373a48", fg="#ffffff", bd=0, font=("Sans", 9, "bold"), command=self.new_menu).pack(fill="x", padx=10, pady=6)

    def show_startup_menu(self):
        dlg = tk.Toplevel(self)
        dlg.title("Cindercrest Springs - Select Park")
        dlg.geometry("470x395")
        dlg.resizable(False, False)
        dlg.configure(bg="#181a20")
        dlg.transient(self)
        dlg.lift()

        tk.Label(dlg, text="CINDERCREST SPRINGS", font=("Sans", 15, "bold"), bg="#181a20", fg="#48b99b").pack(anchor="w", padx=22, pady=(14, 2))
        tk.Label(dlg, text="Choose a scenario to start building your graphical theme park:", font=("Sans", 9), bg="#181a20", fg="#b4b4be").pack(anchor="w", padx=22, pady=(0, 10))

        picked = {"done": False}
        labels = [
            "1. Cindercrest Springs ($10,000 | 350 Guests, 700 Rating, 30d)",
            "2. Sunscorch Gulch ($14,000 | Desert Heat | 500G, 750R)",
            "3. Willowmere Lagoon ($12,500 | Lakeside Scenery | 600G, 800R)",
            "4. Endless Midway ($50,000 | Free Play, No Deadline)",
        ]

        def pick_scen(sid):
            self.park.init_scenario(sid)
            self.shown_win = False
            picked["done"] = True
            dlg.destroy()

        def pick_load():
            if self.park.load():
                self.shown_win = self.park.scen_won
                picked["done"] = True
                dlg.destroy()
            else:
                messagebox.showinfo("Load Park", "Could not load saved park.", parent=dlg)

        for idx, lbl in enumerate(labels, start=1):
            tk.Button(dlg, text=lbl, anchor="w", padx=10, pady=8, bg="#282c38", fg="#ffffff", bd=1, font=("Sans", 8, "bold"), command=lambda s=idx: pick_scen(s)).pack(fill="x", padx=22, pady=4)

        btn_load = tk.Button(dlg, text="Load Saved Park", pady=9, bg="#58a6eb", fg="#ffffff", bd=0, font=("Sans", 9, "bold"), command=pick_load)
        if not os.path.exists(self.park.save_file_path):
            btn_load.configure(state="disabled", bg="#2a3240")
        btn_load.pack(fill="x", padx=22, pady=(12, 8))

        self.wait_window(dlg)
        if not picked["done"]:
            self.park.init_scenario(1)
            self.shown_win = False
        self.refresh_all_ui()

    def set_speed(self, spd):
        self.sim_speed = spd
        self.btn_spd0.configure(bg="#48b99b" if spd == 0 else "#2e323e")
        self.btn_spd1.configure(bg="#48b99b" if spd == 1 else "#2e323e")
        self.btn_spd3.configure(bg="#48b99b" if spd == 3 else "#2e323e")

    def anim_loop(self):
        self.anim_tick += 0.08
        if self.sim_speed > 0:
            self.sim_ms_acc += 45
            if self.sim_ms_acc >= 2400:
                self.sim_ms_acc = 0
                self.advance_days(self.sim_speed)

        vis_guests = min(len(self.guest_dots), max(4, self.park.guests // 12))
        for i in range(vis_guests):
            gd = self.guest_dots[i]
            gd["x"] += gd["vx"]
            gd["y"] += gd["vy"]
            if gd["x"] < 25 or gd["x"] > 640:
                gd["vx"] = -gd["vx"]
            if gd["y"] < 185 or gd["y"] > 435:
                gd["vy"] = -gd["vy"]

        if self.park.weather in ("Rainy", "Storm"):
            for rd in self.rain_drops:
                rd["y"] += rd["spd"]
                rd["x"] -= 1.2
                if rd["y"] > 520:
                    rd["y"] = 0.0
                    rd["x"] = float(self.park.rng.randrange(700))

        self.draw_park()
        self.after(45, self.anim_loop)

    def advance_days(self, count):
        for _ in range(count):
            self.park.simulate_one_day()
            if self.park.game_lost:
                break
        self.refresh_all_ui()
        if self.park.game_lost:
            self.set_speed(0)
            messagebox.showwarning("Park Closed", f"Your park ({self.park.park_name}) closed on Day {self.park.day}!\nCash: ${self.park.cash:,} | Rating: {self.park.rating}", parent=self)
            self.show_startup_menu()
        elif self.park.scen_won and not self.shown_win:
            self.shown_win = True
            self.set_speed(0)
            if messagebox.askyesno("Victory!", f"SCENARIO COMPLETE!\nYou beat {self.park.park_name} on Day {self.park.day}!\n\nContinue playing in Endless Mode?", parent=self):
                self.park.goal_days = 0
            else:
                self.show_startup_menu()
            self.refresh_all_ui()

    def find_free_plot(self):
        for i, r in enumerate(self.park.plots):
            if not r.used:
                return i
        return -1

    def open_coaster_first_free(self, preferred=-1):
        slot = preferred if preferred >= 0 else self.find_free_plot()
        if slot < 0:
            messagebox.showinfo("Park Full", "All 10 plots are full! Click a ride on the map to demolish it.", parent=self)
            return
        CoasterStudioDialog(self, self.park, slot, self.refresh_all_ui)

    def try_build_flat(self, idx, name, rtype, icon, exc, inten, nau, prc, upk, cost):
        if idx == 6 and not self.park.unlock_slide:
            messagebox.showinfo("Locked", "Unlock Mega Water Slide via R&D first!", parent=self)
            return
        if idx == 7 and not self.park.unlock_drop:
            messagebox.showinfo("Locked", "Unlock Space Drop Tower via R&D first!", parent=self)
            return
        if idx == 8 and not self.park.unlock_karts:
            messagebox.showinfo("Locked", "Unlock Cyber Go-Karts via R&D first!", parent=self)
            return
        if idx == 9 and not self.park.unlock_vr:
            messagebox.showinfo("Locked", "Unlock VR Motion Simulator via R&D first!", parent=self)
            return
        if idx == 10 and not self.park.unlock_swing:
            messagebox.showinfo("Locked", "Unlock Sky Slinger via R&D first!", parent=self)
            return
        if idx == 11 and not self.park.unlock_rotor:
            messagebox.showinfo("Locked", "Unlock Vortex Rotor via R&D first!", parent=self)
            return
        if idx == 12 and not self.park.unlock_carpet:
            messagebox.showinfo("Locked", "Unlock Flying Carpet via R&D first!", parent=self)
            return
        if self.park.cash < cost:
            messagebox.showinfo("Not Enough Cash", f"Need ${cost:,}.", parent=self)
            return
        slot = self.find_free_plot()
        if slot < 0:
            messagebox.showinfo("Park Full", "All 10 plots are full! Click a ride on the map to manage or demolish it.", parent=self)
            return
        self.park.cash -= cost
        r = RideSlot()
        r.used, r.name, r.rtype, r.icon_key = True, name, rtype, icon
        r.excitement, r.intensity, r.nausea = exc, inten, nau
        r.ticket_price, r.upkeep, r.reliability = prc, upk, 94
        self.park.plots[slot] = r
        self.park.event_msg = f"Constructed {name} on Plot {slot + 1}!"
        self.refresh_all_ui()

    def build_stall(self, sid, cost):
        if self.park.cash < cost:
            messagebox.showinfo("Not Enough Cash", f"Need ${cost:,}.", parent=self)
            return
        self.park.cash -= cost
        if sid == 0:
            self.park.stall_burger += 1
        elif sid == 1:
            self.park.stall_fries += 1
        elif sid == 2:
            self.park.stall_drink += 1
        elif sid == 3:
            self.park.stall_icecream += 1
        elif sid == 4:
            self.park.stall_shop += 1
        elif sid == 5:
            self.park.stall_restroom += 1
        self.park.event_msg = "Built a new stall on the park plaza!"
        self.refresh_all_ui()

    def build_scenery(self, cost, pts, lit_clr):
        if self.park.cash < cost:
            messagebox.showinfo("Not Enough Cash", f"Need ${cost:,}.", parent=self)
            return
        self.park.cash -= cost
        self.park.scenery_count += 1
        self.park.scenery_pts += pts
        self.park.litter = max(0, self.park.litter - lit_clr)
        self.park.event_msg = "Added new park scenery (+15 Max Guests)!"
        self.refresh_all_ui()

    def adjust_staff(self, role, delta):
        if role == 0:
            self.park.staff_handy = max(0, self.park.staff_handy + delta)
        elif role == 1:
            self.park.staff_mech = max(0, self.park.staff_mech + delta)
        elif role == 2:
            self.park.staff_sec = max(0, self.park.staff_sec + delta)
        elif role == 3:
            self.park.staff_ent = max(0, self.park.staff_ent + delta)
        self.refresh_all_ui()

    def set_rd(self, lvl):
        self.park.rd_level = lvl
        self.refresh_all_ui()

    def adjust_entry(self, delta):
        self.park.entry_fee = max(0, min(80, self.park.entry_fee + delta))
        self.refresh_all_ui()

    def borrow_loan(self):
        if self.park.loan + 2500 <= self.park.max_loan:
            self.park.loan += 2500
            self.park.cash += 2500
            self.refresh_all_ui()
        else:
            messagebox.showinfo("Bank Loan", "Max loan $25,000 reached.", parent=self)

    def repay_loan(self):
        pay = min(2500, self.park.loan)
        if pay > 0 and self.park.cash >= pay:
            self.park.loan -= pay
            self.park.cash -= pay
            self.refresh_all_ui()

    def start_mkt(self, name, cost, days, bonus):
        if self.park.cash >= cost:
            self.park.cash -= cost
            self.park.mkt_name = name
            self.park.mkt_days = days
            self.park.mkt_bonus = bonus
            self.refresh_all_ui()
        else:
            messagebox.showinfo("Marketing", f"Need ${cost:,}.", parent=self)

    def save_park(self):
        self.park.save()
        self.park.event_msg = "Park saved!"
        self.refresh_all_ui()

    def load_park(self):
        if self.park.load():
            self.shown_win = self.park.scen_won
            self.refresh_all_ui()
        else:
            messagebox.showinfo("Load Park", "No saved park found.", parent=self)

    def new_menu(self):
        self.set_speed(0)
        self.show_startup_menu()

    def on_canvas_motion(self, event):
        prev = self.hovered_plot
        self.hovered_plot = -1
        for i, (x1, y1, x2, y2) in enumerate(self.plot_rects):
            if x1 <= event.x <= x2 and y1 <= event.y <= y2:
                self.hovered_plot = i
                break
        if prev != self.hovered_plot:
            self.canvas.configure(cursor="hand2" if self.hovered_plot >= 0 else "")

    def on_canvas_click(self, event):
        for i, (x1, y1, x2, y2) in enumerate(self.plot_rects):
            if x1 <= event.x <= x2 and y1 <= event.y <= y2:
                if not self.park.plots[i].used:
                    if messagebox.askyesno(f"Empty Plot {i + 1}", f"Plot {i + 1} is empty.\nOpen Coaster Studio for Plot {i + 1}?\n(Select 'No' to pick a Flat Ride from the Rides tab.)", parent=self):
                        self.open_coaster_first_free(i)
                    else:
                        self.tabs.select(0)
                else:
                    self.open_manage_ride(i)
                return

    def open_manage_ride(self, idx):
        r = self.park.plots[idx]
        d = tk.Toplevel(self)
        d.title(f"Plot {idx + 1}: {r.name}")
        d.geometry("350x340")
        d.resizable(False, False)
        d.configure(bg="#181a20")
        d.transient(self)
        d.lift()

        lbl = tk.Label(d, text="", justify="left", font=("Sans", 9), bg="#181a20", fg="#ffffff")
        lbl.pack(anchor="w", padx=16, pady=(14, 10))

        def sync():
            st = "BROKEN DOWN" if r.broken else ("OPEN" if r.is_open else "CLOSED")
            lbl.configure(text=(
                f"{r.name} ({r.rtype}) - Level {r.level}/3\n"
                f"Status: {st}  |  Ticket: ${r.ticket_price}  |  Upkeep: ${r.upkeep}/d\n"
                f"Excitement: {r.excitement}  Intensity: {r.intensity}  Nausea: {r.nausea}\n"
                f"Riders: {r.riders:,}  |  Revenue: ${r.revenue:,}"
            ))

        sync()

        def price_chg(delta):
            r.ticket_price = max(0, min(40, r.ticket_price + delta))
            sync()
            self.refresh_all_ui()

        def toggle_open():
            r.is_open = not r.is_open
            sync()
            self.refresh_all_ui()

        def repair_ride():
            if self.park.cash >= 150:
                self.park.cash -= 150
                r.broken = False
                r.reliability = min(99, r.reliability + 4)
                sync()
                self.refresh_all_ui()

        btn_upg = tk.Button(d, text="", pady=6, bg="#48b99b", fg="#ffffff", bd=0, font=("Sans", 9, "bold"))

        def upgrade_ride():
            if r.level >= 3:
                messagebox.showinfo("Upgrade", "Already Max Level 3!", parent=d)
                return
            c = 500 * r.level
            if self.park.cash < c:
                messagebox.showinfo("Upgrade", f"Need ${c}.", parent=d)
                return
            self.park.cash -= c
            r.level += 1
            r.excitement += 8
            r.reliability = min(99, r.reliability + 2)
            btn_upg.configure(text=f"Upgrade (${500 * r.level})")
            sync()
            self.refresh_all_ui()

        btn_upg.configure(text=f"Upgrade (${500 * r.level})", command=upgrade_ride)

        refund = 2500 if r.rtype == "COASTER" else 600

        def demolish():
            if messagebox.askyesno("Confirm", f"Demolish {r.name} for +${refund}?", parent=d):
                self.park.cash += refund
                self.park.plots[idx] = RideSlot()
                self.refresh_all_ui()
                d.destroy()

        row1 = tk.Frame(d, bg="#181a20")
        row1.pack(fill="x", padx=16, pady=4)
        tk.Button(row1, text="Price +$1", width=16, pady=6, bg="#2c303c", fg="#ffffff", bd=0, command=lambda: price_chg(1)).pack(side="left")
        tk.Button(row1, text="Price -$1", width=16, pady=6, bg="#2c303c", fg="#ffffff", bd=0, command=lambda: price_chg(-1)).pack(side="right")

        row2 = tk.Frame(d, bg="#181a20")
        row2.pack(fill="x", padx=16, pady=4)
        tk.Button(row2, text="Toggle Open/Closed", width=16, pady=6, bg="#58a6eb", fg="#ffffff", bd=0, command=toggle_open).pack(side="left")
        tk.Button(row2, text="Repair ($150)", width=16, pady=6, bg="#d7a041", fg="#ffffff", bd=0, command=repair_ride).pack(side="right")

        btn_upg.pack(fill="x", padx=16, pady=6)
        tk.Button(d, text=f"Demolish Ride (+${refund} scrap)", pady=6, bg="#a53a3a", fg="#ffffff", bd=0, command=demolish).pack(fill="x", padx=16, pady=4)

    def refresh_all_ui(self):
        p = self.park
        p.calc_stats()
        self.lbl_header.configure(text=f"{p.park_name}   |   Day {p.day} (M{p.month}/Y{p.year})   |   {p.weather} ({p.temp_f}F)")
        self.lbl_status.configure(text=f"Cash: ${p.cash:,}   |   Loan: ${p.loan:,}   |   Guests: {p.guests}/{p.max_guests}   |   Rating: {p.rating}/999   |   Happy: {p.happiness}%   |   Clean: {p.cleanliness}%")
        if p.goal_days > 0:
            self.lbl_goal.configure(text=f"Scenario Goal: {p.goal_guests} Guests & {p.goal_rating} Rating by Day {p.goal_days}   |   Entry Fee: ${p.entry_fee}   |   Marketing: {p.mkt_name}")
        else:
            self.lbl_goal.configure(text=f"Mode: Endless Sandbox   |   Entry Fee: ${p.entry_fee}   |   Marketing: {p.mkt_name}")

        self.lbl_news.configure(text=f"NEWS: {p.event_msg}")
        self.lbl_thoughts.configure(text=f'GUESTS: "{p.thought1}"  |  "{p.thought2}"')

        self.lbl_ledger.configure(text=(
            "YESTERDAY'S LEDGER\n-----------------------------------\n"
            f"+ Park Entry:    ${p.last_ticket_inc:7,}\n"
            f"+ Ride Tickets:  ${p.last_ride_inc:7,}\n"
            f"+ Food & Shops:  ${p.last_stall_inc:7,}\n"
            f"- Ride Upkeep:   ${p.last_upkeep:7,}\n"
            f"- Staff Wages:   ${p.last_wages:7,}\n"
            f"- Loan Interest: ${p.last_interest:7,}\n"
            "-----------------------------------\n"
            f"Net Profit:      ${p.last_net:7,}\n"
            f"Entry Fee: ${p.entry_fee} | Loan: ${p.loan:,}/${p.max_loan:,}"
        ))

        wages = (p.staff_handy * 45) + (p.staff_mech * 65) + (p.staff_sec * 50) + (p.staff_ent * 40)
        self.lbl_staff.configure(text=(
            f"STAFF ROSTER (Wages: ${wages}/day)\n"
            f"Handymen: {p.staff_handy}   |   Mechanics: {p.staff_mech}\n"
            f"Security: {p.staff_sec}   |   Entertainers: {p.staff_ent}"
        ))

        rd_name = {0: "None", 1: "Low ($75/d)", 2: "Normal ($160/d)", 3: "High ($300/d)"}.get(p.rd_level, "None")
        self.lbl_rd.configure(text=(
            f"R&D LAB: {rd_name} ({p.rd_prog}% to next unlock)\n"
            f"[1] Mega Slide: {'DONE' if p.unlock_slide else 'Locked'}   [2] Drop Tower: {'DONE' if p.unlock_drop else 'Locked'}\n"
            f"[3] Go-Karts:   {'DONE' if p.unlock_karts else 'Locked'}   [4] VR Sim:     {'DONE' if p.unlock_vr else 'Locked'}\n"
            f"[5] Giga Coaster: {'DONE' if p.unlock_giga else 'Locked'}  [6] Sky Slinger: {'DONE' if p.unlock_swing else 'Locked'}\n"
            f"[7] Vortex Rotor: {'DONE' if p.unlock_rotor else 'Locked'}  [8] Flying Carpet: {'DONE' if p.unlock_carpet else 'Locked'}"
        ))

        self.lbl_guest_info.configure(text=(
            f"PARK ANALYTICS\nGuests: {p.guests}/{p.max_guests} (Peak: {p.peak_guests}) | Coasters: {p.coasters_built}\n"
            f"Stalls: {p.stall_burger} Burger, {p.stall_fries} Fries, {p.stall_drink} Drink, "
            f"{p.stall_icecream} IceCream, {p.stall_shop} Shop, {p.stall_restroom} Restroom\n"
            f"Scenery: {p.scenery_count} ({p.scenery_pts} pts) | Litter: {p.litter}%"
        ))

        def chk(b):
            return "[X]" if b else "[ ]"

        self.lbl_ach.configure(text=(
            "ACHIEVEMENTS\n"
            f"{chk(p.ach_coaster)} First Coaster     {chk(p.ach_thrill)} Scream Machine (90+ Exc)\n"
            f"{chk(p.ach_clean)} Spotless Midway   {chk(p.ach_crowd)} Packed House (500G)\n"
            f"{chk(p.ach_five_star)} Five-Star (900+)  {chk(p.ach_rich)} Millionaire ($50k Cash)\n"
            f"{chk(p.ach_research)} Master Engineer   {chk(p.ach_scen)} Scenario Champion"
        ))

    def draw_park(self):
        c = self.canvas
        c.delete("all")
        w = max(680, c.winfo_width())
        h = max(480, c.winfo_height())
        p = self.park

        terrain = "#c4a266" if p.climate == 2 else ("#348056" if p.climate == 3 else "#3a8642")
        c.create_rectangle(0, 0, w, h, fill=terrain, outline="")
        if p.climate == 3:
            c.create_oval(w - 190, h - 135, w + 30, h + 25, fill="#2e76b9", outline="")

        c.create_rectangle(16, 188, w - 16, 222, fill="#b6b0a2", outline="")
        c.create_rectangle(16, 382, w - 16, 416, fill="#b6b0a2", outline="")
        c.create_rectangle(310, 36, 344, h - 16, fill="#b6b0a2", outline="")

        c.create_rectangle(290, 8, 364, 32, fill="#9b3a34", outline="")
        c.create_text(327, 20, text="ENTRANCE", fill="#ffffff", font=("Sans", 8, "bold"))

        # Stalls on plaza
        sx = 30
        for lbl, cnt, col in [
            ("BG", p.stall_burger, "#cd5c5c"),
            ("FR", p.stall_fries, "#daa520"),
            ("DR", p.stall_drink, "#1e90ff"),
            ("IC", p.stall_icecream, "#ff69b4"),
            ("SH", p.stall_shop, "#9370db"),
            ("WC", p.stall_restroom, "#008080"),
        ]:
            if cnt > 0:
                c.create_rectangle(sx, 194, sx + 46, 216, fill=col, outline="#ffffff")
                c.create_text(sx + 23, 205, text=f"{lbl}x{cnt}", fill="#ffffff", font=("Sans", 7, "bold"))
                sx += 52

        # Scenery trees
        for i in range(min(12, p.scenery_count)):
            tx = 20 + (i * 55) % max(100, w - 50)
            ty = 232 if i % 2 == 0 else 428
            c.create_rectangle(tx + 8, ty + 18, tx + 12, ty + 26, fill="#6e482a", outline="")
            c.create_oval(tx, ty, tx + 20, ty + 20, fill="#1e5f2a", outline="")

        # 10 Ride Plots
        for i, (x1, y1, x2, y2) in enumerate(self.plot_rects):
            r = p.plots[i]
            hov = (i == self.hovered_plot)
            pad = "#242832" if r.used else "#2e6234"
            border = "#ffff00" if hov else ("#ff4500" if r.broken else ("#48b99b" if r.used else "#6e9b6e"))
            c.create_rectangle(x1, y1, x2, y2, fill=pad, outline=border, width=3 if hov else 2)
            if not r.used:
                c.create_text((x1 + x2) / 2, y1 + 44, text=f"Plot {i + 1}", fill="#f5f5f5", font=("Sans", 8, "bold"))
                c.create_text((x1 + x2) / 2, y1 + 64, text="[Click to Build]", fill="#90ee90", font=("Sans", 7))
            else:
                self.draw_ride_sprite(c, x1, y1, x2, y2, r)
                c.create_text(x1 + 6, y1 + 9, anchor="w", text=r.name[:14], fill="#ffffff", font=("Sans", 8, "bold"))
                sub = "BROKEN!" if r.broken else (f"${r.ticket_price} | Lv{r.level}" if r.is_open else "CLOSED")
                scol = "#ff4500" if r.broken else ("#90ee90" if r.is_open else "#c0c0c0")
                c.create_text(x1 + 6, y2 - 10, anchor="w", text=sub, fill=scol, font=("Sans", 7))

        # Walking guests
        vis = min(len(self.guest_dots), max(4, p.guests // 12))
        for i in range(vis):
            gd = self.guest_dots[i]
            gx, gy = gd["x"], gd["y"]
            c.create_oval(gx, gy, gx + 6, gy + 6, fill=gd["shirt"], outline="")
            c.create_oval(gx + 1, gy - 3, gx + 5, gy + 1, fill="#ffdab9", outline="")

        # Rain/Storm drops
        if p.weather in ("Rainy", "Storm"):
            for rd in self.rain_drops:
                c.create_line(rd["x"], rd["y"], rd["x"] - 3, rd["y"] + 9, fill="#a8d8ff", width=1)

    def draw_ride_sprite(self, c, x1, y1, x2, y2, r):
        cx = (x1 + x2) / 2.0
        cy = (y1 + y2) / 2.0 + 2.0
        spd = self.anim_tick if (r.is_open and not r.broken) else 0.0

        if r.rtype == "COASTER":
            c.create_line(x1 + 10, cy + 20, x1 + 34, cy - 22, cx, cy + 10, x2 - 30, cy - 26, x2 - 10, cy + 20, fill="#eb7362", width=3)
            c.create_oval(cx - 14, cy - 18, cx + 14, cy + 10, outline="#58a6eb", width=2)
            t = (spd * 0.45) % 1.0
            car_x = x1 + 12 + t * ((x2 - x1) - 26)
            car_y = cy - abs(math.sin(t * math.pi * 2.0)) * 22.0 + 6.0
            c.create_rectangle(car_x - 6, car_y - 4, car_x + 6, car_y + 3, fill="#ffd700", outline="")
        elif r.icon_key == "FERRIS":
            c.create_oval(cx - 26, cy - 26, cx + 26, cy + 26, outline="#58a6eb", width=3)
            for k in range(6):
                a = spd * 0.5 + k * math.pi / 3.0
                gx = cx + math.cos(a) * 26.0
                gy = cy + math.sin(a) * 26.0
                c.create_line(cx, cy, gx, gy, fill="#d3d3d3")
                c.create_oval(gx - 4, gy - 4, gx + 4, gy + 4, fill="#ffd700", outline="")
        elif r.icon_key == "CAROUSEL":
            c.create_arc(cx - 26, cy - 26, cx + 26, cy + 4, start=0, extent=180, fill="#dc143c", outline="")
            for k in range(4):
                hx = cx + math.sin(spd + k * 1.5) * 18.0
                hy = cy + 6 + math.cos(spd + k * 1.5) * 4.0
                c.create_oval(hx - 4, hy - 4, hx + 4, hy + 4, fill="#ffffff", outline="")
        elif r.icon_key == "PIRATE":
            sw = math.sin(spd * 1.4) * 22.0
            c.create_line(cx, cy - 24, cx + sw, cy + 12, fill="#c0c0c0")
            c.create_arc(cx + sw - 18, cy - 7, cx + sw + 18, cy + 11, start=180, extent=180, fill="#8b4513", outline="")
        elif r.icon_key == "DROP":
            c.create_rectangle(cx - 4, cy - 28, cx + 4, cy + 28, fill="#708090", outline="")
            dy = cy - 24 + (0.5 + 0.5 * math.sin(spd * 1.8)) * 42.0
            c.create_rectangle(cx - 14, dy, cx + 14, dy + 8, fill="#ff4500", outline="")
        elif r.icon_key == "SWING":
            pivot_y = cy - 24.0
            c.create_line(cx - 18, cy + 22, cx, pivot_y, fill="#c0c0c0", width=2)
            c.create_line(cx + 18, cy + 22, cx, pivot_y, fill="#c0c0c0", width=2)
            swing = math.sin(spd * 1.6) * 0.9
            ex = cx + math.sin(swing) * 34.0
            ey = pivot_y + math.cos(swing) * 34.0
            c.create_line(cx, pivot_y, ex, ey, fill="#ffd700", width=2)
            c.create_rectangle(ex - 7, ey - 3, ex + 7, ey + 4, fill="#ff4500", outline="")
        elif r.icon_key == "ROTOR":
            c.create_oval(cx - 24, cy - 22, cx + 24, cy + 22, outline="#c0c0c0", width=2)
            c.create_oval(cx - 12, cy - 11, cx + 12, cy + 11, outline="#808080", width=2)
            for k in range(5):
                a = spd * 1.8 + k * math.pi * 2.0 / 5.0
                px = cx + math.cos(a) * 18.0
                py = cy + math.sin(a) * 16.0
                c.create_oval(px - 3, py - 3, px + 3, py + 3, fill="#ffff00", outline="")
        elif r.icon_key == "CARPET":
            c.create_line(cx - 26, cy - 18, cx + 26, cy - 18, fill="#ebcd5a", width=2)
            c.create_line(cx - 22, cy - 18, cx - 22, cy + 16, fill="#ebcd5a", width=2)
            c.create_line(cx + 22, cy - 18, cx + 22, cy + 16, fill="#ebcd5a", width=2)
            wave = math.sin(spd * 2.0) * 5.0
            c.create_rectangle(cx - 24, cy + 2 + wave, cx + 24, cy + 10 + wave, fill="#c71585", outline="")
            c.create_rectangle(cx - 20, cy + 11 + wave, cx + 20, cy + 16 + wave, fill="#c71585", outline="")
            c.create_oval(cx - 14, cy + 2 + wave, cx - 8, cy + 8 + wave, fill="#ffffff", outline="")
            c.create_oval(cx + 8, cy + 2 + wave, cx + 14, cy + 8 + wave, fill="#ffffff", outline="")
        else:
            col = "#00bfff" if r.rtype == "WATER" else ("#ff4500" if r.rtype == "THRILL" else "#9370db")
            c.create_oval(cx - 22, cy - 20, cx + 22, cy + 20, fill=col, outline="")
            ox = cx + math.cos(spd * 1.6) * 12.0
            oy = cy + math.sin(spd * 1.6) * 10.0
            c.create_oval(ox - 5, oy - 5, ox + 5, oy + 5, fill="#ffff00", outline="")

        if r.broken:
            c.create_oval(cx - 12, cy - 12, cx + 12, cy + 12, fill="#dc2828", outline="")
            c.create_text(cx, cy, text="!", fill="#ffffff", font=("Sans", 11, "bold"))


if __name__ == "__main__":
    sp = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/.krill_cindercrest_save.ini")
    app = MainGameApp(sp)
    app.mainloop()
PYTHON_EOF
