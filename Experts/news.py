from ecocal import *


def main() -> None:
   ec = Calendar(startHorizon="2025-4-1",
                 endHorizon="2025-07-15",
                 withDetails=True,
                 nbThreads=20,
                 preBuildCalendar=True,
                 )
   print(ec)
   # On-disk saving of detailed calendar
   ec.saveCalendar()

if __name__ == "__main__":
   main()