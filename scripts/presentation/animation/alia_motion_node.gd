class_name AliaMotionNode
extends Node

## Nodo de acceso en el árbol de ALIA para SecondaryMotionController y AnimationController.
## AliaPresentation avanza estos controladores en orden dentro de su _process.

var controller: RefCounted
var idle: AliaIdleController
var turn: AliaTurnController
var gait: AliaGait
