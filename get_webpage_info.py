from selenium import webdriver
from selenium.webdriver.common.by import By
from selenium.webdriver.chrome.service import Service
from webdriver_manager.chrome import ChromeDriverManager
import time

# 1. SETUP
options = webdriver.ChromeOptions()
options.page_load_strategy = 'eager'
driver = webdriver.Chrome(service=Service(ChromeDriverManager().install()), options=options)

# 2. GO TO THE SITE
print("Loading site...")
url = "https://docs.oklahomacounty.org/AssessorWP5/DefaultSearch.asp"
driver.get(url)
time.sleep(3) # Wait for it to settle

# 3. INSPECT THE PAGE
print("\n--- FINDING ALL INPUT BOXES ---")
inputs = driver.find_elements(By.TAG_NAME, "input")

if len(inputs) == 0:
    print("WARNING: No inputs found! The site might use Frames.")
    # Check for frames
    frames = driver.find_elements(By.TAG_NAME, "frame")
    print(f"Frames detected: {len(frames)}")
else:
    for i in inputs:
        # Print the 'name' and 'id' of every box so we can pick the right one
        try:
            print(f"Found Input -> Name: '{i.get_attribute('name')}' | ID: '{i.get_attribute('id')}' | Placeholder: '{i.get_attribute('placeholder')}'")
        except:
            pass

print("-------------------------------")
print("Keep this window open and check the Terminal output.")
# driver.quit() # Keep open so you can see