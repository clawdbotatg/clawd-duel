//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import "./DeployHelpers.s.sol";
import { DeployCLAWDDuel } from "./DeployCLAWDDuel.s.sol";
contract DeployScript is ScaffoldETHDeploy {
  function run() external { DeployCLAWDDuel d = new DeployCLAWDDuel(); d.run(); }
}
