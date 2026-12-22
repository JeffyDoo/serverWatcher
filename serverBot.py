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

@tasks.loop(seconds=2)
async def check_alerts():
    if select.select([sys.stdin], [], [], 0)[0]:
        msg = sys.stdin.readline().strip()
        user = await bot.fetch_user(OWNER_ID)

        if msg == "batOver":
            await user.send("**Low Battery!** Reply `!lowerbat` to enable power saver.")
        elif msg == "tempOver":
            await user.send("**High CPU Temp!** Reply `!lowercpu` to cool down the CPU.")
        elif msg == "lidChanged":
            await user.send("**Lid Status Changed:** Your server's lid was opened or closed.")
        elif msg == "brightChanged":
            await user.send("**Brightness Changed:** Your server's brightness level changed.")
        elif msg == "newWifi":
            await user.send("**Wi-Fi Changed:** Connected to a new network.")
        elif msg == "highRam":
            await user.send("**High RAM Usage** High RAM usages has been detected on you server.")
        elif msg == "lowDisk": 
            await user.send("**Low Disk Space** Your server is running out of disk space")
        elif msg == "powerLost":
            await user.send("**Power Lost** Your server has lost power")
        elif msg == "powerGained":
            await user.send("**Charging** Your server has begin to charge")
        elif msg == "usbInserted":
            await user.send("**USB Inserted** A USB device has been connected to your server")
        elif msg == "usbRemoved":
            await user.send("**USB Removed** A USB device has been removed from your server")


@bot.event
async def on_ready():
    print(f"Logged in as {bot.user}")
    check_alerts.start()

@bot.command()
async def lowerbat(ctx):
    if ctx.author.id == OWNER_ID:
        subprocess.run(["./server.sh", "lowerBat"])
        await ctx.send("Power saver enabled (dimmed screen and CPU set to powersave).")

@bot.command()
async def lowercpu(ctx):
    if ctx.author.id == OWNER_ID:
        subprocess.run(["./server.sh", "lowerCpu"])
        await ctx.send("CPU governor set to powersave.")
@bot.command()
async def status(ctx):
    if ctx.author.id == OWNER_ID:
        out = subprocess.check_output(["./server.sh", "status"], text=True)
        await ctx.send(f"**Server Status:** {out.strip()}")


bot.run(os.environ["BOT_TOKEN"])










