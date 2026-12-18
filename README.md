Game concept

New York Zombie Survival is a 3D third-person zombie shooter set in Manhattan. You fight hordes with six weapons, activate radio beacons, take an elevator to the rooftop, and escape on a helicopter.

Current progress

- [x] Movement, aiming, reloading, and 6 weapons
- [x] Zombie AI with wall climbing, aggression on beacons/lights, and extra headshot damage
- [x] 5x5 Manhattan city map with day/night lighting
- [x] 4 levels, 4 difficulties, HUD, beacons, and win/loss screens
- [x] Working glass elevators with sliding doors
- [x] Sound effects and wind (partial: no 3D audio or music yet)
- [x] 5 enterable buildings and street traffic (partial: no car or prop collisions yet)
- [ ] Smart zombie pathfinding around buildings
- [ ] Settings menu and saved high scores

Prototype screenshots

![gameplay view](screen1.png)
Short caption for screenshot 1.

![Beacon activation](screen2.png)
Short caption for screenshot 2.

How one feature works

- Component: Zombie AI, wall climbing, and headshot damage
- Trigger: Runs continuously while zombies are spawned, and gets stronger when the player turns on lights/beacons.
- How it works: Zombies get angry and rush toward the player when they light up beacons, climb walls when blocked, and take extra headshot damage with knockback and blood effects.
- Predicted change: Lowering the headshot damage multiplier makes zombies take normal damage in the head and makes fights harder.

Semester 2 roadmap

- Smart Pathfinding (High): Zombies route around buildings and through doors.
- 3D Audio & Music (High): Add positional sound effects and background music.
- Street Colliders (Medium): Add collisions for cars, benches, trees, and park walls.
- Settings & Saves (Medium): Add options menu and save best scores.
- More Interiors & Shop (Low): Open more buildings and add a supply shop.
