@flowEntities @contentrepository
Feature: A specialization variant keeps the disabled state of the dimension it takes over

  With EN falling back to DE, a page created in DE also covers EN. When the folder is disabled in EN
  only, the page's EN row is disabled by inheritance. Creating the EN specialization of the page
  replaces that row: it must keep the EN disabled level, not copy the DE one.
  See Dimensions_DisabledParentInTargetDimension.feature for the peer variant case.

      lady-eleonode-rootford
      └─ site-of-folders         (Test.Routing.Page, name "node1", segment "site-ignored")
         └─ folder-a              (Folder, hide=true, segment "folder-a")   <- disabled in EN only
            └─ child-in-folder    (Test.Routing.Page, segment "child")      <- specialized DE -> EN afterwards

  Background:
    Given using the following content dimensions:
      | Identifier | Values | Generalizations |
      | language   | de, en | en->de          |
    And using the following node types:
    """yaml
    'Neos.Neos:Sites':
      superTypes:
        'Neos.ContentRepository:Root': true
    'Neos.Neos:Document': {}
    'Neos.Neos:Content': {}
    'Neos.Neos:Test.Routing.Page':
      superTypes:
        'Neos.Neos:Document': true
      properties:
        uriPathSegment:
          type: string
    'Sandstorm.NodeTypes.Folder:Mixin.HideUriSegment':
      abstract: true
      properties:
        hideSegmentInUriPath:
          type: boolean
          defaultValue: true
    'Sandstorm.NodeTypes.Folder:Document.Folder':
      superTypes:
        'Neos.Neos:Document': true
        'Sandstorm.NodeTypes.Folder:Mixin.HideUriSegment': true
      properties:
        uriPathSegment:
          type: string
    """
    And using identifier "default", I define a content repository
    And I am in content repository "default"
    And I am user identified by "initiating-user-identifier"
    When the command CreateRootWorkspace is executed with payload:
      | Key                | Value           |
      | workspaceName      | "live"          |
      | newContentStreamId | "cs-identifier" |
    And I am in workspace "live" and dimension space point {"language": "de"}
    And the command CreateRootNodeAggregateWithNode is executed with payload:
      | Key             | Value                    |
      | nodeAggregateId | "lady-eleonode-rootford" |
      | nodeTypeName    | "Neos.Neos:Sites"        |
    And the following CreateNodeAggregateWithNode commands are executed:
      | nodeAggregateId | parentNodeAggregateId  | nodeTypeName                                  | initialPropertyValues                                          | nodeName |
      | site-of-folders | lady-eleonode-rootford | Neos.Neos:Test.Routing.Page                   | {"uriPathSegment": "site-ignored"}                             | node1    |
      | folder-a        | site-of-folders        | Sandstorm.NodeTypes.Folder:Document.Folder    | {"uriPathSegment": "folder-a", "hideSegmentInUriPath": true}   | folderA  |
      | child-in-folder | folder-a               | Neos.Neos:Test.Routing.Page                   | {"uriPathSegment": "child"}                                    | child    |
    And A site exists for node name "node1"
    And the sites configuration is:
    """yaml
    Neos:
      Neos:
        sites:
          'node1':
            preset: 'default'
            uriPathSuffix: ''
            contentDimensions:
              defaultDimensionSpacePoint:
                language: de
              resolver:
                factoryClassName: Neos\Neos\FrontendRouting\DimensionResolution\Resolver\UriPathResolverFactory
                options:
                  segments:
                    -
                      dimensionIdentifier: language
                      dimensionValueMapping:
                        de: ''
                        en: en
    """

  Scenario: The specialized page is offline while its folder is disabled in the specialized dimension
    When the command DisableNodeAggregate is executed with payload:
      | Key                          | Value                |
      | nodeAggregateId              | "folder-a"           |
      | coveredDimensionSpacePoint   | {"language":"en"}    |
      | nodeVariantSelectionStrategy | "allSpecializations" |
    And the command CreateNodeVariant is executed with payload:
      | Key             | Value             |
      | nodeAggregateId | "child-in-folder" |
      | sourceOrigin    | {"language":"de"} |
      | targetOrigin    | {"language":"en"} |
    Then No node should match URL "/en/child"
    When I am on URL "/child"
    Then the matched node should be "child-in-folder" in dimension '{"language":"de"}'

  Scenario: Re-enabling the folder in the specialized dimension brings the specialized page online
    When the command DisableNodeAggregate is executed with payload:
      | Key                          | Value                |
      | nodeAggregateId              | "folder-a"           |
      | coveredDimensionSpacePoint   | {"language":"en"}    |
      | nodeVariantSelectionStrategy | "allSpecializations" |
    And the command CreateNodeVariant is executed with payload:
      | Key             | Value             |
      | nodeAggregateId | "child-in-folder" |
      | sourceOrigin    | {"language":"de"} |
      | targetOrigin    | {"language":"en"} |
    And the command EnableNodeAggregate is executed with payload:
      | Key                          | Value                |
      | nodeAggregateId              | "folder-a"           |
      | coveredDimensionSpacePoint   | {"language":"en"}    |
      | nodeVariantSelectionStrategy | "allSpecializations" |
    And I am on URL "/en/child"
    Then the matched node should be "child-in-folder" in dimension '{"language":"en"}'
