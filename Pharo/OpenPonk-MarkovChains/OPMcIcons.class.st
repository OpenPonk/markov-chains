"
An icon utility provider supplying visual icons for Markov Chain diagrams, states, and transitions.
"
Class {
	#name : 'OPMcIcons',
	#superclass : 'OPIcons',
	#category : 'OpenPonk-MarkovChains-Icons',
	#package : 'OpenPonk-MarkovChains',
	#tag : 'Icons'
}

{ #category : 'accessing - icons' }
OPMcIcons class >> opMcDiagramIcon [
	"Answers the icon for a Markov chain diagram."

	^ self iconAt: #opMcDiagramIcon fromContents: self opMcDiagramIconContents
]

{ #category : 'private - contents' }
OPMcIcons class >> opMcDiagramIconContents [

	^ 'iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAAZElEQVR4XmMY9OA/pZr/k2vIf3JccgCIM4H4EZomGP0EiNOBeD8uA5jQnI0LM+NzBRMe5xLUjM3ZhMQxwD8khVeA+BwQX0LS+I+YwGSEYmRbYWIkxT8hMbwG8KGJ8VOaKgcxAAB3TSmQepiP1wAAAABJRU5ErkJggg=='
]

{ #category : 'accessing - icons' }
OPMcIcons class >> opMcStateIcon [
	"Answers the icon for a Markov chain state."

	^ self iconAt: #opMcStateIcon fromContents: self opMcStateIconContents
]

{ #category : 'private - contents' }
OPMcIcons class >> opMcStateIconContents [
	"Answers base64 encoded PNG data for a Markov chain state."

	^ 'iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAABmJLR0QA/wD/AP+gvaeTAAAA
CXBIWXMAAAsTAAALEwEAmpwYAAAAB3RJTUUH3gwREQMGFh81tQAAABl0RVh0Q29tbWVudABD
cmVhdGVkIHdpdGggR0lNUFeBDhcAAACSSURBVDjLrdO9DcJADIbhR4QG6QbJEvQZAIpscHuk
YpX02SEFy6SlCY1pgBDy80purE/32WebTxJqdBgiusglM9QY0SOjjMiRG0PzlSYE+YdBDk0z
5VyZp3qvJP3hPFVJern3ltOjLnBDi/vCB464ijGVKyooMRxspMAZjxUtXHDa/Im7jHHzIu2y
yrsc06pzfgKTTTJXZ7zJ7gAAAABJRU5ErkJggg=='
]

{ #category : 'accessing - icons' }
OPMcIcons class >> opMcTransitionIcon [
	"Answers the icon for a Markov chain transition."

	^ self iconAt: #opMcTransitionIcon fromContents: self opMcTransitionIconContents
]

{ #category : 'private - contents' }
OPMcIcons class >> opMcTransitionIconContents [
	"Answers base64 encoded PNG data for a Markov chain transition."

	^ 'iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAABmJLR0QA/wD/AP+gvaeTAAAA
CXBIWXMAAAsTAAALEwEAmpwYAAAAB3RJTUUH3gwREQch13lF2gAAABl0RVh0Q29tbWVudABD
cmVhdGVkIHdpdGggR0lNUFeBDhcAAABqSURBVDjLY2AYBcQCRlwSzCQY8p+BgeEdAwPDKUpc
cICBgeEKAwODArKEBQkG/WBgYLBmYGCYwsDA0MDAwNDIwsDA4E+iN/5D2cEMDAyNpHolF2pA
LkyAhQTNdxgYGJ7gixFCQGc0NWMHAKweDmH+UsOrAAAAAElFTkSuQmCC'
]
