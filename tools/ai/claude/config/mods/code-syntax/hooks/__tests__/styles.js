import { fileURLToPath } from 'node:url';
import { read } from 'firost';
import { readData } from '../readData.js';
import { getStyle } from '../styles.js';

describe('getStyle', () => {
  const data = {
    scopeGroups: {
      keyword: 'Keyword',
      title: 'Function',
      'title.class': 'Type',
      comment: 'Comment',
      number: 'Missing',
    },
    neovimSyntax: {
      default: {
        Keyword: { color: 'keyword', bold: true },
        Function: { color: 'function' },
        Type: { color: 'type' },
        Comment: { color: 'comment', italic: true },
      },
    },
    colors: {
      keyword: { hex: '#111111' },
      function: { hex: '#222222' },
      type: { hex: '#333333' },
      comment: { hex: '#444444' },
    },
  };

  it.each([
    { input: 'keyword', expected: { color: '#111111', bold: true } },
    { input: 'comment', expected: { color: '#444444', italic: true } },
    { input: 'title.class', expected: { color: '#333333' } },
    { input: 'title.function', expected: { color: '#222222' } },
    { input: 'string', expected: undefined },
    { input: 'number', expected: undefined },
    { input: 'language:xml', expected: undefined },
  ])('styles the scope $input', ({ input, expected }) => {
    const actual = getStyle(input, '', data);

    expect(actual).toEqual(expected);
  });

  it.each([
    {
      title: 'The rule of the block language wins over the default rule',
      scope: 'property',
      language: 'yaml',
      expected: { color: '#222222' },
    },
    {
      title: 'A rule of the capture linked to the group wins too',
      scope: 'keyword',
      language: 'lua',
      expected: { color: '#333333' },
    },
    {
      title: 'A fence alias uses the rules of its language',
      scope: 'property',
      language: 'yml',
      expected: { color: '#222222' },
    },
    {
      title: 'A parser named unlike its language is matched',
      scope: 'keyword',
      language: 'ts',
      expected: { color: '#444444' },
    },
    {
      title: 'A language without specific rules uses the default rules',
      scope: 'property',
      language: 'rust',
      expected: { color: '#111111' },
    },
    {
      title: 'A rule of another parser in the section is ignored',
      scope: 'property',
      language: 'go',
      expected: { color: '#111111' },
    },
    {
      title: 'An entry of the table for a language wins over the common one',
      scope: 'keyword',
      language: 'docker',
      expected: { color: '#222222' },
    },
  ])('$title', ({ scope, language, expected }) => {
    const languageData = {
      scopeGroups: {
        keyword: 'Keyword',
        'dockerfile:keyword': 'dockerfileKeyword',
        property: '@property',
      },
      neovimSyntax: {
        default: {
          Keyword: { color: 'plain' },
          '@property': { color: 'plain' },
        },
        dockerfile: { dockerfileKeyword: { color: 'yaml' } },
        go: { '@property.gotmpl': { color: 'yaml' } },
        lua: { '@keyword.lua': { color: 'lua' } },
        typescript: { '@keyword.tsx': { color: 'tsx' } },
        yaml: { '@property.yaml': { color: 'yaml' } },
      },
      colors: {
        plain: { hex: '#111111' },
        yaml: { hex: '#222222' },
        lua: { hex: '#333333' },
        tsx: { hex: '#444444' },
      },
    };

    const actual = getStyle(scope, language, languageData);

    expect(actual).toEqual(expected);
  });

  it.each([
    { input: 'quote', language: 'markdown' },
    { input: 'strong', language: 'markdown' },
    { input: 'bullet', language: 'markdown' },
    { input: 'code', language: 'markdown' },
    { input: 'link', language: 'markdown' },
    { input: 'selector-tag', language: 'css' },
    { input: 'selector-attr', language: 'css' },
    { input: 'selector-pseudo', language: 'css' },
  ])(
    'has a style for the scope $input of $language',
    async ({ input, language }) => {
      const root = fileURLToPath(new URL('../..', import.meta.url));
      const realData = await readData({
        plugin: { root: root.replace(/\/$/, '') },
        fs: { read },
      });

      const actual = getStyle(input, language, realData);

      expect(actual).toHaveProperty('color');
    },
  );
});
