import os, sys, asyncio, subprocess, discord
from discord.ext import commands

bot = commands.Bot(command_prefix="!", intents=discord.Intents.default())
OWNER_ID = int(os.environ["USER_ID"])

class BatteryAlertView(discord.ui.View):
    async def interaction_check(self, interaction: discord.Interaction) -> bool:
        return interaction.user.id == OWNER_ID

    @discord.ui.button(label="Enable Power Saver", style=discord.ButtonStyle.primary)
    async def lower_battery_usage(self, interaction: discord.Interaction, button: discord.ui.Button):
        subprocess.run(["./server.sh", "lowerBat"])
        await interaction.response.edit_message(
            content="**Power Saver Enabled** — Dimmed brightness and switched CPU to powersave.",
            view=None,
        )

    @discord.ui.button(label="Ignore Alert", style=discord.ButtonStyle.secondary)
    async def ignore_alert(self, interaction: discord.Interaction, button: discord.ui.Button):
        subprocess.run(["./server.sh", "ignore"])
        await interaction.response.edit_message(
            content="**Battery Alert Ignored** — No changes made to system power settings.",
            view=None,
        )

class CpuTempAlertView(discord.ui.View):
    async def interaction_check(self, interaction: discord.Interaction) -> bool:
        return interaction.user.id == OWNER_ID

    @discord.ui.button(label="Cool Down CPU", style=discord.ButtonStyle.danger)
    async def lower_cpu_temp(self, interaction: discord.Interaction, button: discord.ui.Button):
        subprocess.run(["./server.sh", "lowerCpu"])
        await interaction.response.edit_message(
            content="**CPU Cooldown Triggered** — Switched CPU governor to powersave.",
            view=None,
        )

    @discord.ui.button(label="Ignore Alert", style=discord.ButtonStyle.secondary)
    async def ignore_alert(self, interaction: discord.Interaction, button: discord.ui.Button):
        subprocess.run(["./server.sh", "ignore"])
        await interaction.response.edit_message(
            content="**CPU Temp Alert Ignored** — Leaving CPU performance unchanged.",
            view=None,
        )

@bot.event
async def on_ready():
    user = await bot.fetch_user(OWNER_ID)
    loop = asyncio.get_running_loop()
    while True:
        line = await loop.run_in_executor(None, sys.stdin.readline)
        if not line:
            break
        msg = line.strip()
        if msg == "batOver":
            await user.send(
                "**Low Battery Warning:** Your server's battery dropped below your set threshold.",
                view=BatteryAlertView(),
            )
        elif msg == "tempOver":
            await user.send(
                "**High CPU Temperature Warning:** Your server's CPU exceeded your set threshold.",
                view=CpuTempAlertView(),
            )
        elif msg == "lidChanged":
            await user.send("**Lid Status Changed:** Your server's laptop lid was opened or closed.")
        elif msg == "brightChanged":
            await user.send("**Brightness Changed:** Your server's screen brightness level changed.")
        elif msg == "newWifi":
            await user.send("**Wi-Fi Changed:** Your server connected to a new Wi-Fi network.")

bot.run(os.environ["BOT_TOKEN"])
