# daml-syndicated-loan

### Syndicated lending, modeled end-to-end on Daml.

Origination · underwriting · syndication · servicing: a full loan lifecycle on the ledger, built on [daml-finance](https://github.com/digital-asset/daml-finance).

[![Built with Daml](https://img.shields.io/badge/Daml-1D345D)](https://www.daml.com/) [![Built with Nix](https://img.shields.io/static/v1?logo=nixos&logoColor=white&label=&message=Built%20with%20Nix&color=41439a)](https://nixos.org) [![Obsidian](https://img.shields.io/badge/Obsidian-Systems-white)](https://obsidian.systems)

```
$ nix-shell                  # pull the pinned toolchain (prebuilt, from the cache)

[nix-shell]$ daml test       # compile and run the full test suite
```

A syndicated loan is a loan issued by multiple parties (the participants) via an intermediary (the agent or arranger) to a borrower. This repository models the complete workflow in [Daml](https://www.daml.com/): loan application, underwriting, mandate, bid solicitation, book building, agreement signing, settlement, and scheduled repayment, with lifecycle and settlement handled through the daml-finance library.

![Syndicated Loan Summary](./doc/syndicated-loan-summary.png)

## Why this project?

- **The full lifecycle, not a toy.** Pre-mandate, post-mandate, and post-signing phases are all modeled: application → underwriting → mandate letter → bid solicitation → pending agreement → multi-party signing → bond origination → coupon servicing.
- **Built on daml-finance interfaces.** Core business logic in [`daml/Workflow`](./daml/Workflow) depends only on daml-finance *interface* packages, enforced mechanically by [`check_modules.sh`](./check_modules.sh) in the release build, so the workflows stay decoupled from any particular asset implementation.
- **Real instruments.** Originated loans become fixed-rate bonds lifecycled through `Daml.Finance.Lifecycle`, with cash and bond legs settled atomically via `Daml.Finance.Settlement`.
- **Tested against a live ledger.** The same Daml Script suites run locally against the sandbox and remotely against Daml Hub.

## The workflow

![Lending and Servicing Workflow](./flowchart.png)

The three phases of a syndicated transaction:

> The first is the pre-mandate phase during which the details of the proposed transaction are pitched, discussed and finalised. [...] The second phase is the post-mandate phase during which the syndication itself takes place, and the facility agreements along with associated documentation are negotiated. [...] The third and final phase is the post-signing phase, which lasts for the life of the facility itself.

Source: [*Syndicated Lending: Practice and Documentation*](https://financialmarketstoolkit.cliffordchance.com/en/financial-markets-resources/resources-by-type/guides/syndicated-lending-7th-edition--december-2019-.html) (Clifford Chance)

### Parties

* a **borrower** who requests a loan from an agent;
* an **agent** (also called an arranger) who collects the borrower's information, underwrites the loan, and proposes it to participant lenders;
* **participants**, who review the agent's proposals and offer loans for set sums and interest rates;
* an **underwriter**, who assesses the borrower's creditworthiness;
* a **central bank** ("fed"), acting as cash custodian.

## Quick start

The toolchain is pinned with Nix via [nix-daml-sdk](https://github.com/obsidiansystems/nix-daml-sdk):

```
nix-shell
```

Inside the shell you can run any [`daml` command](https://docs.daml.com/tools/assistant.html):

* `daml build`: compile the DAR package for deployment
* `daml test`: run the full Daml Script test suite
* `daml studio`: open the IDE and step through scenarios

Not a Nix user? Install the [Daml SDK](https://docs.daml.com/getting-started/installation.html) manually (version pinned in [`daml.yaml`](./daml.yaml)) and the same commands work.

### Running against a sandbox

```
source scripts/helper.sh
build      # daml build -o syndicated-lending.dar
sandbox    # daml sandbox --dar syndicated-lending.dar
script     # run Tests.IDE:goldenTestIDE against localhost:6865
```

### Running against Daml Hub

```
scripts/run_live_tests.sh syndicated-lending.dar
```

This requires fresh Hub access tokens in `participants.json` and real ledger party IDs in `ledger-parties.json` (matching the `LedgerParties` record in [`daml/Scripts/Parties.daml`](./daml/Scripts/Parties.daml)); the script preflights both and refuses placeholders.

## Project layout

* [`daml/Workflow`](./daml/Workflow): core business-logic templates. May only import daml-finance *interface* packages (enforced by `check_modules.sh`).
* [`daml/Scripts`](./daml/Scripts): one-off setup scripts; may also use implementation packages.
* [`daml/Tests`](./daml/Tests): Daml Script test suites; `Tests.Main` composes the phases.
* [`daml/Util`](./daml/Util): shared helpers.
* [`.lib`](./.lib): precompiled daml-finance dependencies, refreshed with `./get-dependencies.sh`.

## Future directions

* Agent fees
* Covenants, and loan modification/acceleration on covenant breach
* Interest rate modifications (variable rate or contractual)
* More complex disbursements, e.g. drawing requests and conditions (construction loans)
* Loans with private lender identities, e.g. crowdfunding
* Lender actions by vote
* Multi-tranche loans

## References

[<img src="./doc/tombstone.png" alt="Announcement or *tombstone* of a syndicated loan" width="300"/>](./doc/tombstone.png)

- [Syndicated Lending: Practice and Documentation](https://financialmarketstoolkit.cliffordchance.com/en/financial-markets-resources/resources-by-type/guides/syndicated-lending-7th-edition--december-2019-.html)
- [Syndicated Lending (Essential Capital Markets)](https://www.elsevier.com/books/syndicated-lending/fight/978-0-7506-5907-9)

## About Obsidian Systems

daml-syndicated-loan is built and maintained by **[Obsidian Systems](https://obsidian.systems)**. We provide frontier engineering for high-assurance systems. We're long-time stewards of open-source Nix and Haskell tooling, including [Obelisk](https://github.com/obsidiansystems/obelisk), [Reflex](https://reflex-frp.org/), and [nix-thunk](https://github.com/obsidiansystems/nix-thunk), and we build production Daml and Canton applications.

If you're working with Daml, Canton, or Nix and want a partner to help design, build, or ship it, we'd love to hear from you.

- Website: [https://obsidian.systems](https://obsidian.systems)
- Blog: [https://blog.obsidian.systems](https://blog.obsidian.systems)
- GitHub: [https://github.com/obsidiansystems](https://github.com/obsidiansystems)

## License

daml-syndicated-loan is released under the [BSD-3-Clause License](./LICENSE), © 2022–2026 Obsidian Systems LLC. The Daml SDK and the daml-finance libraries it builds on are distributed under their own upstream licenses.
