import pandas as pd
import time
import random
import re
from selenium import webdriver
from selenium.webdriver.common.by import By
from selenium.webdriver.common.keys import Keys
from selenium.webdriver.chrome.service import Service
from webdriver_manager.chrome import ChromeDriverManager

# 1. LOAD DATA
try:
    df = pd.read_csv("property_locations_final.csv")
except FileNotFoundError:
    print("Error: 'property_locations_final.csv' not found.")
    exit()

# 2. FILTER: OKC Market + FIRST 5 ROWS
df_test = df[df['City/Market'] == 'OKC'].head(5).copy()

print(f"Starting FRAME-HUNTER run for {len(df_test)} properties...")

# 3. SETUP BROWSER
options = webdriver.ChromeOptions()
options.page_load_strategy = 'eager'
options.add_argument("--disable-blink-features=AutomationControlled")
options.add_argument("user-agent=Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36")
# options.add_argument("--headless") # Keep off to watch

driver = webdriver.Chrome(service=Service(ChromeDriverManager().install()), options=options)

results = []

# 4. THE LOOP
for index, row in df_test.iterrows():
    original_address = row['Address']
    
    # --- CLEANING ---
    clean_addr = re.split(r'(?i)oklahoma city|okc|moore|edmond|midwest city', original_address)[0]
    clean_addr = re.split(r'(?i)unit|apt|ste|#', clean_addr)[0]
    clean_addr = clean_addr.replace(',', '').replace('.', '')
    clean_addr = re.sub(r'(\d+)(st|nd|rd|th)', r'\1', clean_addr, flags=re.IGNORECASE)
    search_term = clean_addr.strip()
    
    print(f"Looking up: '{search_term}'...")

    try:
        # Use the specific Address Search URL you found
        driver.get("https://docs.oklahomacounty.org/AssessorWP5/AddressSearch.asp")
        
        # Search
        search_box = driver.find_element(By.NAME, "FormattedLocation") 
        search_box.clear()
        search_box.send_keys(search_term)
        search_box.send_keys(Keys.RETURN)
        
        time.sleep(2)
        
        # --- HANDLE THE CLICK & TRANSITION ---
        
        # 1. Store the ID of the current window (so we can come back if needed)
        main_window = driver.current_window_handle
        
        # 2. Try to Click
        try:
            # Click the first link in the table (Account Number)
            driver.find_element(By.CSS_SELECTOR, "table a").click()
            time.sleep(2)
        except:
            print("  -> No clickable results found.")
            results.append({'Address': original_address, 'Status': 'Not Found', 'Raw_Data': ''})
            continue

        # 3. CHECK FOR NEW TABS (The Pop-up Trap)
        if len(driver.window_handles) > 1:
            print("  -> New tab detected! Switching...")
            driver.switch_to.window(driver.window_handles[-1])
            time.sleep(1)

        # 4. CHECK FOR FRAMES (The 1990s Trap)
        # We assume data is in the main body, but if not, we switch to frame
        page_text = driver.find_element(By.TAG_NAME, "body").text
        
        if "Market Value" not in page_text:
            # Try switching to the first frame/iframe if it exists
            frames = driver.find_elements(By.TAG_NAME, "frame")
            if frames:
                print("  -> Frames detected! Switching to Frame 0...")
                driver.switch_to.frame(0)
                page_text = driver.find_element(By.TAG_NAME, "body").text
            else:
                # Try iFrames
                iframes = driver.find_elements(By.TAG_NAME, "iframe")
                if iframes:
                    print("  -> iFrames detected! Switching to iFrame 0...")
                    driver.switch_to.frame(0)
                    page_text = driver.find_element(By.TAG_NAME, "body").text

        # 5. GRAB DATA
        if "Market Value" in page_text:
            print("  -> FOUND! (Market Value detected)")
            results.append({'Address': original_address, 'Status': 'Found', 'Raw_Data': page_text[:1000]})
        else:
            print(f"  -> Data missing. Current URL: {driver.current_url}")
            results.append({'Address': original_address, 'Status': 'Click Failed', 'Raw_Data': ''})
            
        # Close tab if we opened one, otherwise just go back
        if len(driver.window_handles) > 1:
            driver.close()
            driver.switch_to.window(main_window)

    except Exception as e:
        print(f"  -> Error: {e}")
        results.append({'Address': original_address, 'Status': 'Error', 'Raw_Data': str(e)})

    time.sleep(random.uniform(3, 5))

# 5. SAVE
df_results = pd.DataFrame(results)
df_results.to_csv("okc_tax_test_results.csv", index=False)
driver.quit()
print("Test complete.")