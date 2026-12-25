"
Handles the import and export of Markov Chain diagrams to and from GraphML format.
"
Class {
	#name : 'OPMcGraphML',
	#superclass : 'Object',
	#category : 'OpenPonk-MarkovChains-Serialization',
	#package : 'OpenPonk-MarkovChains',
	#tag : 'Serialization'
}

{ #category : 'exporting' }
OPMcGraphML class >> exportPackage: aModel [
	| baseName |
	baseName := (aModel respondsTo: #name)
		ifTrue: [ aModel name ]
		ifFalse: [ nil ].
	(baseName isNil or: [ baseName trimBoth isEmpty ]) ifTrue: [ baseName := 'export' ].
	OPExportFileDialog
		exportBlock: [ self new export: aModel ]
		defaultFileName: (FileNameSanitizer sanitize: baseName trimBoth) , '.graphml'
		extensions: #( graphml xml )
		named: 'GraphML files'
		title: 'Choose a GraphML file to export to'
]

{ #category : 'importing' }
OPMcGraphML class >> importFile: aFile intoModel: aModel inEditor: anEditor [

	| importer parsedModel oldElements |
	importer := self new.
	parsedModel := [ importer parseModelFrom: aFile ]
		               on: Error
		               do: [ :error |
				               UIManager default abort: 'Failed to import GraphML: ' , error messageText.
				               ^ self ].
	(aModel elements isNotEmpty and: [
			 (UIManager default
				  confirm: 'Importing GraphML will replace the current model''s contents. Continue?'
				  label: 'Import from GraphML') not ]) ifTrue: [ ^ self ].
	oldElements := aModel elements copy.
	importer replaceModel: aModel withParsedModel: parsedModel.
	self updateModelAfterImport: anEditor removingViewModelsFor: oldElements.
	InformativeNotification signal: 'Imported from ' , aFile fullName
]

{ #category : 'importing' }
OPMcGraphML class >> importToModel: aModel inEditor: anEditor [
	"Imports GraphML model data into aModel and refreshes the diagram controller and layout in anEditor."

	(StOpenFilePresenter newApplication: OPApplication current)
		title: 'Choose a GraphML file to import from';
		okAction: [ :file | self importFile: file intoModel: aModel inEditor: anEditor ];
		extensions: #( graphml xml ) named: 'GraphML files';
		open
]

{ #category : 'importing' }
OPMcGraphML class >> updateModelAfterImport: anEditor [

	self updateModelAfterImport: anEditor removingViewModelsFor: #(  )
]

{ #category : 'importing' }
OPMcGraphML class >> updateModelAfterImport: anEditor removingViewModelsFor: oldElements [

	| diagramController projectController activeModel openDiagrams removedElements |
	diagramController := anEditor diagramController.
	projectController := diagramController projectController.
	activeModel := diagramController model.
	openDiagrams := IdentitySet new.
	removedElements := IdentitySet withAll: oldElements.

	projectController controllers
		select: [ :eachDiagramController | eachDiagramController model == activeModel ]
		thenDo: [ :eachDiagramController |
				| staleController |
				eachDiagramController deselectAll.
				eachDiagramController diagramElement ifExists: [ :activeDiagram | openDiagrams add: activeDiagram ].
				[
					staleController := eachDiagramController controllers
						                   detect: [ :eachController | eachController diagramElement isDiagramOnly not ]
						                   ifNone: [ nil ].
					staleController isNotNil ] whileTrue: [
						staleController model ifNotNil: [ :eachModelElement | removedElements add: eachModelElement ].
						staleController removeControllerAndDiagramElement ].
				eachDiagramController updateCanvas ].

	(projectController project diagramsOf: activeModel)
		reject: [ :eachDiagram | openDiagrams includes: eachDiagram ]
		thenDo: [ :eachClosedDiagram |
				| staleElement |
				[
					staleElement := eachClosedDiagram ownedElements
						                detect: [ :eachDiagramElement | eachDiagramElement isDiagramOnly not ]
						                ifNone: [ nil ].
					staleElement isNotNil ] whileTrue: [
						staleElement modelElement ifNotNil: [ :eachModelElement | removedElements add: eachModelElement ].
						staleElement remove ] ].

	removedElements do: [ :eachRemovedElement | projectController viewModelRegistry removeViewModelFor: eachRemovedElement ].

	anEditor workbench projectTree refresh.
	diagramController showAllElements.
	diagramController layouter defaultLayout.
	projectController undoManager clear
]

{ #category : 'public-exporting' }
OPMcGraphML >> export: aModel [
	^ (MustacheTemplate on: self template)
		value:
			{(#dateTime -> DateAndTime now truncated).
			(#model -> aModel).
			(#states
				->
					(aModel states
						collect: [ :each | 
							Dictionary
								with: #uuid -> each uuid
								with: #name -> each name
								with: #graphmlType -> each graphmlType ]))} asDictionary
]

{ #category : 'importing' }
OPMcGraphML >> import: aXml [

	^ self parseModelFrom: aXml
]

{ #category : 'importing' }
OPMcGraphML >> import: aXml into: aModel [

	| parsedModel |
	parsedModel := self parseModelFrom: aXml.
	^ self replaceModel: aModel withParsedModel: parsedModel
]

{ #category : 'public-exporting' }
OPMcGraphML >> nodeForType: aType [
	^ OPMcState new
]

{ #category : 'importing' }
OPMcGraphML >> parseEdge: anEdgeElement into: parsedModel nodes: nodes [

	| edgeData edge |
	edgeData := (anEdgeElement / #data collect: [ :data | (data attributeAt: #key) -> data stringValue ]) asDictionary.
	edge := OPMcTransition new.
	edge
		uuid: (self parseUuid: (anEdgeElement attributeAt: #id) label: 'edge');
		name: (edgeData at: #name);
		source: (nodes at: (self parseUuid: (anEdgeElement attributeAt: #source) label: 'edge source'));
		target: (nodes at: (self parseUuid: (anEdgeElement attributeAt: #target) label: 'edge target')).
	parsedModel add: edge
]

{ #category : 'importing' }
OPMcGraphML >> parseModelFrom: aXml [

	| doc graphs graph graphData parsedModel nodes |
	doc := XMLDOMParser parse: aXml.
	graphs := doc root / #graph.
	graphs ifEmpty: [ self error: 'Missing <graph> element in GraphML' ].
	graph := graphs first.
	graphData := (graph / #data collect: [ :each | (each attributeAt: #key) -> each stringValue ]) asDictionary.
	parsedModel := OPMc new.
	parsedModel uuid: (self parseUuid: (graph attributeAt: #id) label: 'graph').
	parsedModel name: (graphData at: #name).
	nodes := Dictionary new.
	graph / #node do: [ :each | self parseNode: each into: parsedModel nodes: nodes ].
	graph / #edge do: [ :each | self parseEdge: each into: parsedModel nodes: nodes ].
	^ parsedModel
]

{ #category : 'importing' }
OPMcGraphML >> parseNode: aNodeElement into: parsedModel nodes: nodes [

	| nodeData nodeUuid node |
	nodeData := (aNodeElement / #data collect: [ :data | (data attributeAt: #key) -> data stringValue ]) asDictionary.
	nodeUuid := self parseUuid: (aNodeElement attributeAt: #id) label: 'node'.
	(nodes includesKey: nodeUuid) ifTrue: [ self error: 'Duplicate node UUID in GraphML: ' , nodeUuid asString ].
	node := self nodeForType: (nodeData at: #'node-type').
	node uuid: nodeUuid.
	node name: (nodeData at: #name).
	nodes at: nodeUuid put: node.
	parsedModel add: node
]

{ #category : 'importing' }
OPMcGraphML >> parseUuid: aString label: aLabel [

	(aString isNil or: [ aString isEmpty ]) ifTrue: [
			self error: (String streamContents: [ :stream |
						 stream nextPutAll: 'Missing '.
						 stream nextPutAll: aLabel.
						 stream nextPutAll: ' UUID in GraphML' ]) ].
	^ [ UUID fromString: aString ]
		  on: Error
		  do: [
				  self error: (String streamContents: [ :stream |
							   stream nextPutAll: 'Invalid '.
							   stream nextPutAll: aLabel.
							   stream nextPutAll: ' UUID in GraphML: '.
							   stream nextPutAll: aString asString ]) ]
]

{ #category : 'importing' }
OPMcGraphML >> replaceModel: aModel withParsedModel: parsedModel [

	| importedStates importedTransitions |
	importedStates := parsedModel states copy.
	importedTransitions := parsedModel transitions copy.
	importedStates do: [ :eachState |
			eachState unsubscribe: parsedModel.
			eachState uuid: UUID new ].
	importedTransitions do: [ :eachTransition |
			eachTransition unsubscribe: parsedModel.
			eachTransition uuid: UUID new ].
	aModel silentlyDo: [
			aModel removeAll.
			aModel name: parsedModel name.
			aModel addAll: importedStates.
			aModel addAll: importedTransitions ].
	aModel announce: (OPModelContentReplaced model: aModel).
	aModel changed.
	^ aModel
]

{ #category : 'public-exporting' }
OPMcGraphML >> template [
	<script: '(XMLDOMParser parse: self new template) inspect'>
	^ '<?xml version="1.0" encoding="UTF-8"?>
<graphml
	xmlns="http://graphml.graphdrawing.org/xmlns"  
	xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
	xsi:schemaLocation="http://graphml.graphdrawing.org/xmlns
	http://graphml.graphdrawing.org/xmlns/1.0/graphml.xsd">

	<key id="name" attr.name="element name" attr.type="string" for="all" />
	<key id="generated" attr.name="generation datetime" attr.type="string" for="graph" />
	<key id="node-type" attr.name="node type" attr.type="string" for="node" />

	<graph id="{{model.uuid}}" edgedefault="directed">
		<data key="name">{{model.name}}</data>
		<data key="generated">{{dateTime}}</data>
		{{# states }}
		<node id="{{uuid}}">
			<data key="name">{{name}}</data>
			<data key="node-type">{{graphmlType}}</data>
		</node>
		{{/ states }}
		{{# model.transitions }}
		<edge id="{{uuid}}" source="{{source.uuid}}" target="{{target.uuid}}">
			<data key="name">{{name}}</data>
		</edge>
		{{/ model.transitions }}
	</graph>
</graphml>'
]
