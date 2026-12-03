# Bomb Defusal Field Manual (Model-V)

## Section 1: Wire Cut Protocol
Wires are numbered from top to bottom. Use the section for the number of wires and follow the first matching rule.

### 4 Wires

1. If there is more than one **Red** wire AND the last digit of the Bomb Code is odd:
   * Cut the **Second wire** (Wire 2/Index 1).
2. Otherwise, if the last wire is **Yellow** AND there are no **Blue** wires:
   * Cut the **First wire** (Wire 1/Index 0).
3. Otherwise, if there is exactly one **Green** wire:
   * Cut the **Third wire** (Wire 3/Index 2).
4. Otherwise, if none of the above apply:
   * Cut the **Fourth wire** (Wire 4/Index 3).

### 5 Wires
1. If there is more than one **Yellow** wire AND the Bomb Code is odd, cut **wire 5**.
2. Otherwise, if there are no **Red** wires, cut **wire 2**.
3. Otherwise, if there is exactly one **Blue** wire, cut **wire 4**.
4. Otherwise, cut **wire 1**.

### 6 Wires
1. If there are no **Yellow** wires AND the Bomb Code is even, cut **wire 3**.
2. Otherwise, if the last wire is **Red**, cut **wire 4**.
3. Otherwise, if there are at least two **Blue** wires, cut **wire 5**.
4. Otherwise, cut **wire 6**.

---

## Section 2: Core PIN Disarm Code
Once the primary wire circuit is safely severed, calculate the 16-bit disarm key:

* Take the 4-digit hexadecimal `Bomb Code` displayed on the terminal.
* Calculate: `Disarm PIN = Bomb Code XOR 0x5A5A`.
* Enter the resulting hexadecimal value into the keypad terminal to trigger full defusal.