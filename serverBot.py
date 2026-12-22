import os
import sys
import select
import subprocess
import discord
from discord.ext import commands, tasks

intents = discord.Intents.default()
intents.message_content = True
bot = commands.Bot(command_prefix="!", intents=intents)

OWNER_ID = int(os.environ["USER_ID"])
SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
SERVER_SH = os.path.join(SCRIPT_DIR, "server.sh")

ALERTS = {
    "batOver": ("Low Battery", "Battery dropped below your limit. Reply `!lowerbat` to turn on power saver.", discord.Color.orange()),
    "tempOver": ("High CPU Temp", "CPU temp passed your limit. Reply `!lowercpu` to cool it down.", discord.Color.red()),
    "lidChanged": ("Lid Moved", "The server lid was opened or closed.", discord.Color.blurple()),
    "brightChanged": ("Brightness Changed", "Screen brightness just changed.", discord.Color.blurple()),
    "newWifi": ("Wi-Fi Changed", "Connected to a different Wi-Fi network.", discord.Color.blurple()),
    "highRam": ("High RAM Usage", "RAM usage passed your limit.", discord.Color.red()),
    "lowDisk": ("Low Disk Space", "Free disk space dropped below your limit.", discord.Color.red()),
    "powerLost": ("Unplugged", "Server lost AC power and is running on battery.", discord.Color.orange()),
    "powerGained": ("Charging", "Server is plugged in and charging.", discord.Color.green()),
    "usbInserted": ("USB Plugged In", "A USB device was connected to the server.", discord.Color.blurple()),
    "usbRemoved": ("USB Unplugged", "A USB device was removed from the server.", discord.Color.blurple()),
}

@tasks.loop(seconds=2)
async def check_alerts():
    if select.select([sys.stdin], [], [], 0)[0]:
        msg = sys.stdin.readline().strip()
        if msg in ALERTS:
            title, desc, color = ALERTS[msg]
            user = await bot.fetch_user(OWNER_ID)
            embed = discord.Embed(title=title, description=desc, color=color)
            await user.send(embed=embed)

@bot.event
async def on_ready():
    print(f"Logged in as {bot.user}")
    check_alerts.start()

@bot.command()
async def lowerbat(ctx):
    if ctx.author.id == OWNER_ID:
        subprocess.run([SERVER_SH, "lowerBat"])
        await ctx.send("Power saver on (screen dimmed to 10% and CPU set to powersave).")

@bot.command()
async def lowercpu(ctx):
    if ctx.author.id == OWNER_ID:
        subprocess.run([SERVER_SH, "lowerCpu"])
        await ctx.send("CPU governor set to powersave.")

@bot.command()
async def status(ctx):
    if ctx.author.id == OWNER_ID:
        out = subprocess.check_output([SERVER_SH, "status"], text=True)
        embed = discord.Embed(title="Server Status", description=out.strip(), color=discord.Color.green())
        await ctx.send(embed=embed)

bot.run(os.environ["BOT_TOKEN"])
