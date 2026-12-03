# Bomb Defusal Field Manual (Model-V)

## Section 1: Wire Cut Protocol
The wires are numbered from top to bottom. Pick the section depending on the number of wires and follow the first matching rule.

### 4 Wires

1. If there is more than one **red** wire AND the Bomb Code is odd, cut **Wire 2**.
2. Otherwise, if the last wire is **yellow** AND there are no **blue** wires, cut **Wire 1**.
3. Otherwise, if there is exactly one **green** wire, cut **Wire 3**.
4. Otherwise, cut **Wire 4**.

### 5 Wires
1. If there is more than one **yellow** wire AND the Bomb Code is odd, cut **Wire 5**.
2. Otherwise, if there are no **red** wires, cut **Wire 2**.
3. Otherwise, if there is exactly one **blue** wire, cut **Wire 4**.
4. Otherwise, cut **Wire 1**.

### 6 Wires
1. If there are no **yellow** wires AND the Bomb Code is even, cut **Wire 3**.
2. Otherwise, if the last wire is **red**, cut **Wire 4**.
3. Otherwise, if there are at least two **blue** wires, cut **Wire 5**.
4. Otherwise, cut **Wire 6**.

---

## Section 2: Core PIN Disarm Code
Once the primary wire circuit is safely severed, calculate the 16-bit disarm key:

* Take the 4-digit hexadecimal `Bomb Code` displayed on the terminal.
* Calculate: `Disarm PIN = Bomb Code XOR 0x5A5A` (by hand or with a tool like [xor.pw](https://xor.pw/)).
* Enter the resulting hexadecimal value into the keypad terminal to trigger the bomb defusal.